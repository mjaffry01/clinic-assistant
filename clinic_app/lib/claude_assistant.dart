import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'assistant.dart';

/// Why there is no answer, in words for the doctor.
class AssistantProblem implements Exception {
  final String message;

  /// The model and time used, when Claude was asked.
  final Map<String, dynamic>? call;
  const AssistantProblem(this.message, [this.call]);
}

/// "claude-opus-5-5" as "Claude Opus 5.5".
String modelName(String id) {
  final parts = id.split('-');
  final words = [for (final p in parts) if (int.tryParse(p) == null) p[0].toUpperCase() + p.substring(1)];
  return [...words, parts.where((p) => int.tryParse(p) != null).join('.')].join(' ').trim();
}

/// Asks Claude through the clinic server, which holds the API key. The app never sees the key.
class ClaudeAssistant implements Assistant {
  final Uri server;
  final String accessCode;
  const ClaudeAssistant(this.server, this.accessCode);

  @override
  bool get practice => false;

  /// The address, or null if it is not safe to use. Outside this computer, only an encrypted address will do.
  static Uri? address(String typed) {
    final u = Uri.tryParse(typed.trim());
    if (u == null || u.host.isEmpty) return null;
    final here = const {'localhost', '127.0.0.1'}.contains(u.host);
    return u.scheme == 'https' || (u.scheme == 'http' && here) ? u.replace(path: '/') : null;
  }

  static const _reasons = {
    'access_code': 'The access code is not right. Copy it again from the server window into Settings.',
    'no_key': 'The server has no Claude key yet. Close the server window, open it again and enter the key.',
    'key': 'Claude did not accept the key saved on the server.',
    'credit': 'The Claude account has no credit left, or has reached its spending limit.',
    'daily_limit': "Today's limit for assistant requests has been reached.",
    'declined': 'Claude declined to answer this one. Please carry on without it.',
    'busy': 'Claude is busy right now. Please try again in a minute.',
    'slow': 'Claude took too long to answer. Please try again.',
    'offline': 'The server could not reach Claude. Check the internet connection.',
    'too_long': 'The notes are too long to send.',
  };

  Future<Map<String, dynamic>> _send(Future<http.Response> Function(Map<String, String> headers) request,
      {required int seconds}) async {
    final http.Response r;
    try {
      r = await request({'authorization': 'Bearer $accessCode', 'content-type': 'application/json'})
          .timeout(Duration(seconds: seconds));
    } on TimeoutException {
      throw AssistantProblem(_reasons['slow']!);
    } catch (_) {
      throw const AssistantProblem('The assistant server is not running. Open it on this computer and try again.');
    }
    Object? json;
    try {
      json = jsonDecode(utf8.decode(r.bodyBytes));
    } on FormatException {
      json = null;
    }
    if (r.statusCode == 200 && json is Map<String, dynamic>) return json;
    throw AssistantProblem(
        _reasons[json is Map ? json['error'] : null] ?? 'The assistant could not answer. Please carry on without it.',
        json is Map ? json['call'] as Map<String, dynamic>? : null);
  }

  /// Checks the address and access code. Returns whether the server has a Claude key.
  Future<bool> check() async =>
      (await _send((h) => http.get(server.resolve('health'), headers: h), seconds: 10))['hasKey'] == true;

  @override
  Future<Map<String, dynamic>> ask(AssistantTask task, Map<String, dynamic> input) => _send(
      (h) => http.post(server.resolve('ask'), headers: h, body: jsonEncode({'task': task.name, 'input': input})),
      seconds: 120);
}
