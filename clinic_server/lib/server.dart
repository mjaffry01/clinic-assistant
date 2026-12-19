import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'tasks.dart';

/// A failure the app can explain to the doctor. The codes are listed in the app's claude_assistant.dart.
class Problem implements Exception {
  final int status;
  final String code;

  /// The model and time used, when Claude was asked.
  final Map<String, dynamic>? call;
  const Problem(this.status, this.code, [this.call]);
}

/// Answers the clinic app on this computer only, and is the only part that knows the Claude key.
/// It never prints or stores what a request or a reply says.
class ClinicServer {
  final String accessCode;
  final String? claudeKey;
  final Uri claude;
  final int dailyLimit;
  final Duration patience, pause;
  final void Function(String) log;
  late final HttpServer _http;
  var _day = '', _used = 0;

  ClinicServer({
    required this.accessCode,
    required this.claudeKey,
    Uri? claude,
    this.dailyLimit = 200,
    this.patience = const Duration(seconds: 110),
    this.pause = const Duration(seconds: 2),
    this.log = print,
  }) : claude = claude ?? Uri.parse('https://api.anthropic.com');

  int get port => _http.port;

  Future<void> start([int port = 8787]) async {
    _http = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    _http.listen((r) => unawaited(_handle(r)));
  }

  Future<void> stop() => _http.close(force: true);

  Future<void> _handle(HttpRequest r) async {
    final out = r.response;
    var status = 200;
    Map<String, dynamic> body;
    try {
      // Other websites open in a browser on this computer must not be able to use the server.
      final origin = r.headers.value('origin');
      if (origin != null) {
        if (!const {'localhost', '127.0.0.1'}.contains(Uri.tryParse(origin)?.host)) throw const Problem(403, 'origin');
        out.headers
          ..set('access-control-allow-origin', origin)
          ..set('access-control-allow-headers', 'authorization, content-type')
          ..set('vary', 'origin');
      }
      if (r.method == 'OPTIONS') {
        body = {};
      } else {
        if (r.headers.value('authorization') != 'Bearer $accessCode') throw const Problem(401, 'access_code');
        body = switch ((r.method, r.uri.path)) {
          ('GET', '/health') => {'hasKey': claudeKey != null},
          ('POST', '/ask') => await _ask(await _read(r)),
          _ => throw const Problem(404, 'not_found'),
        };
      }
    } on Problem catch (p) {
      status = p.status;
      body = {'error': p.code, 'call': ?p.call};
    } catch (e) {
      log('Unexpected problem: ${e.runtimeType}');
      status = 500;
      body = {'error': 'server'};
    }
    try {
      out
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..headers.set('cache-control', 'no-store')
        ..write(jsonEncode(body));
      await out.close();
    } catch (_) {
      // The app has gone away.
    }
  }

  Future<Map<String, dynamic>> _read(HttpRequest r) async {
    final bytes = <int>[];
    await for (final part in r) {
      bytes.addAll(part);
      if (bytes.length > 100000) throw const Problem(413, 'too_long');
    }
    try {
      return jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } catch (_) {
      throw const Problem(400, 'request');
    }
  }

  Future<Map<String, dynamic>> _ask(Map<String, dynamic> request) async {
    final name = request['task'], input = request['input'], task = tasks[name];
    if (task == null || input is! Map || !task.fields.containsAll(input.keys)) throw const Problem(400, 'request');
    if (claudeKey == null) throw const Problem(503, 'no_key');
    final today = DateTime.now().toIso8601String().substring(0, 10);
    if (_day != today) {
      _day = today;
      _used = 0;
    }
    if (_used >= dailyLimit) throw const Problem(429, 'daily_limit');
    _used++;
    final watch = Stopwatch()..start();
    try {
      final reply = await _askClaude(task, jsonEncode(input), watch);
      final usage = reply['usage'] as Map? ?? {};
      // The reply names the model that really answered, which can be a fallback.
      final call = {
        'model': reply['model'] ?? task.model,
        'seconds': watch.elapsed.inSeconds,
        'tokensIn': usage['input_tokens'],
        'tokensOut': usage['output_tokens'],
      };
      log('${_clock()} $name: ${call['model']}, ${call['seconds']} s, ${call['tokensIn']} tokens in, '
          '${call['tokensOut']} out, request $_used of $dailyLimit today');
      return {..._answer('$name', reply), 'call': call};
    } on Problem catch (p) {
      log('${_clock()} $name failed: ${p.code}, ${task.model}');
      throw Problem(p.status, p.code, {'model': task.model, 'seconds': watch.elapsed.inSeconds});
    }
  }

  String _clock() => DateTime.now().toIso8601String().substring(11, 19);

  Map<String, dynamic> _answer(String name, Map<String, dynamic> reply) {
    // A declined or cut-off reply is never shown, even in part.
    if (reply['stop_reason'] == 'refusal') throw const Problem(502, 'declined');
    if (reply['stop_reason'] != 'end_turn') throw const Problem(502, 'bad_reply');
    try {
      final text = [for (final b in reply['content'] as List) if (b['type'] == 'text') b['text']].join();
      final json = jsonDecode(text) as Map<String, dynamic>;
      if (name == 'notes') {
        json['vitals'] = {
          for (final v in json['vitals'] as List)
            if ((v['value'] as String).trim().isNotEmpty) v['name'] as String: (v['value'] as String).trim(),
        };
      }
      return json;
    } catch (_) {
      throw const Problem(502, 'bad_reply');
    }
  }

  Future<Map<String, dynamic>> _askClaude(ClaudeTask task, String input, Stopwatch watch) async {
    final body = {
      'model': task.model,
      'max_tokens': 16000,
      'system': task.system,
      'output_config': {
        'effort': task.effort,
        'format': {'type': 'json_schema', 'schema': task.schema},
      },
      if (task.fallback) 'fallbacks': 'default',
      'messages': [
        {'role': 'user', 'content': input},
      ],
    };
    for (var attempt = 1;; attempt++) {
      final left = patience - watch.elapsed;
      if (left <= Duration.zero) throw const Problem(504, 'slow');
      try {
        final (status, reply) = await _call('POST', '/v1/messages', left, body: body, fallback: task.fallback);
        if (status == 200) return reply;
        final error = reply['error'] as Map? ?? {};
        log('${_clock()} Claude answered $status ${error['type']}, request id ${reply['request_id']}');
        final code = _codeFor(status, error);
        if (code != 'busy' || attempt == 3) throw Problem(502, code);
      } on TimeoutException {
        throw const Problem(504, 'slow');
      } on IOException {
        if (attempt == 3) throw const Problem(502, 'offline');
      }
      await Future<void>.delayed(pause * attempt);
    }
  }

  static String _codeFor(int status, Map error) {
    final spent = (error['details'] as Map?)?['error_code'] == 'enforced_spend_limit_reached';
    return switch (status) {
      _ when spent => 'credit',
      401 || 403 => 'key',
      402 => 'credit',
      429 || >= 500 => 'busy',
      _ => 'claude_request',
    };
  }

  Future<(int, Map<String, dynamic>)> _call(String method, String path, Duration limit,
      {Map<String, dynamic>? body, bool fallback = false}) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    Future<(int, Map<String, dynamic>)> run() async {
      final r = await client.openUrl(method, claude.resolve(path));
      r.followRedirects = false; // the key goes to this address only
      r.headers
        ..set('x-api-key', claudeKey!)
        ..set('anthropic-version', '2026-10-21')
        ..contentType = ContentType.json;
      if (fallback) r.headers.set('anthropic-beta', 'server-side-fallback-2026-07-01');
      if (body != null) r.add(utf8.encode(jsonEncode(body)));
      final reply = await r.close();
      final text = await utf8.decodeStream(reply);
      try {
        return (reply.statusCode, jsonDecode(text) as Map<String, dynamic>);
      } catch (_) {
        return (reply.statusCode == 200 ? 502 : reply.statusCode, <String, dynamic>{}); // not from Claude's API
      }
    }

    try {
      return await run().timeout(limit);
    } finally {
      client.close(force: true);
    }
  }

  static const rejected = 'Claude did not accept this key.';

  /// Checks the key with a free request. Returns null when it works, or what is wrong.
  Future<String?> checkKey() async {
    for (final model in {for (final t in tasks.values) t.model}) {
      try {
        final (status, reply) = await _call('GET', '/v1/models/$model', const Duration(seconds: 20));
        if (status == 404) return 'This key cannot use the model $model.';
        if (status == 401 || status == 403) return rejected;
        if (status != 200) return 'Claude answered with an error ($status ${(reply['error'] as Map?)?['type'] ?? ''}).';
      } on Exception {
        return 'Claude could not be reached. Check the internet connection.';
      }
    }
    return null;
  }
}
