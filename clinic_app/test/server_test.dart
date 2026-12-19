// The app's client, the real clinic server and a stand-in for Claude, all talking over real connections.
import 'dart:convert';
import 'dart:io';

import 'package:clinic_app/app_state.dart';
import 'package:clinic_app/assistant.dart';
import 'package:clinic_app/claude_assistant.dart';
import 'package:clinic_app/models.dart';
import 'package:clinic_app/rules.dart';
import 'package:clinic_app/screens/assistant_panel.dart';
import 'package:clinic_app/seed.dart';
import 'package:clinic_app/store.dart';
import 'package:flutter_test/flutter_test.dart';

// ignore_for_file: avoid_relative_lib_imports
import '../../clinic_server/lib/server.dart';
import '../../clinic_server/lib/tasks.dart';

const key = 'sk-ant-made-up-for-tests-only', code = 'test-access-code';

void main() {
  late HttpServer claude;
  late ClinicServer server;
  late List<(HttpHeaders, Map<String, dynamic>)> seen;
  late List<(int, Map<String, dynamic>)> replies; // the last one repeats
  late List<String> logs;

  Map<String, dynamic> message(Object json, {String stop = 'end_turn'}) => {
        'content': [
          {'type': 'thinking', 'thinking': ''},
          {'type': 'text', 'text': jsonEncode(json)},
        ],
        'stop_reason': stop,
        'model': 'claude-opus-4-8',
        'usage': {'input_tokens': 10, 'output_tokens': 5},
      };
  (int, Map<String, dynamic>) error(int status, String type, [String? detail]) => (
        status,
        {
          'type': 'error',
          'error': {'type': type, if (detail != null) 'details': {'error_code': detail}},
          'request_id': 'req_1',
        }
      );

  Future<void> startServer({String? claudeKey = key, int limit = 200, Duration patience = const Duration(seconds: 9)}) async {
    server = ClinicServer(
        accessCode: code,
        claudeKey: claudeKey,
        claude: Uri.parse('http://127.0.0.1:${claude.port}'),
        dailyLimit: limit,
        patience: patience,
        pause: const Duration(milliseconds: 5),
        log: logs.add);
    await server.start(0);
    addTearDown(server.stop);
  }

  ClaudeAssistant app([String c = code]) => ClaudeAssistant(Uri.parse('http://127.0.0.1:${server.port}/'), c);

  setUp(() async {
    seen = [];
    logs = [];
    replies = [(200, message({'summary': 'ठीक है'}))];
    claude = await HttpServer.bind('127.0.0.1', 0);
    claude.listen((r) async {
      final text = await utf8.decodeStream(r);
      seen.add((r.headers, text.isEmpty ? {} : jsonDecode(text)));
      final (status, body) = replies.length > 1 ? replies.removeAt(0) : replies.first;
      if (status == 0) return; // never answers
      r.response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(body));
      await r.response.close();
    });
    addTearDown(() => claude.close(force: true));
  });

  final p = Patient(id: 'p', name: 'Rahul Verma', phone: '9812345678', age: 34, ageOn: DateTime(2026), sex: 'Male',
      allergies: [noneKnown]);
  final v = Visit(id: 'v', patientId: 'p', date: DateTime(2026, 12, 19), note: 'Rahul has fever')..toggleComplaint('Fever');

  Future<String> problem(Future<Object?> f) async {
    try {
      await f;
    } on AssistantProblem catch (e) {
      return e.message;
    }
    return 'no problem';
  }

  test('a real visit goes through, with the right request and no name', () async {
    await startServer();
    replies = [
      (200, message({
        'redFlags': ['Rule out dengue'],
        'diagnoses': [
          {'name': 'Viral fever (B34.9)', 'rank': 'Most likely', 'certainty': 'Clinical only', 'supports': 'Fever', 'against': ''},
        ],
        'next': 'Ask', 'ask': [], 'ruledOut': [], 'tests': [], 'basis': 'Fever only.',
      })),
    ];
    final j = await app().ask(AssistantTask.diagnosis, visitInput(v, p, [], medicines: draftMedicines()));
    expect(Suggestions.fromJson(j).diagnoses.single.name, 'Viral fever (B34.9)');
    final (headers, body) = seen.single;
    expect(headers.value('x-api-key'), key);
    expect(headers.value('anthropic-version'), '2026-10-21');
    expect(headers.value('anthropic-beta'), 'server-side-fallback-2026-07-01');
    expect((body['model'], body['fallbacks']), ('claude-opus-5-5', 'default'));
    final sent = body['messages'][0]['content'] as String;
    expect(sent, contains('Paracetamol 650 mg | doses'));
    expect(sent, allOf(isNot(contains('Rahul')), isNot(contains('98123'))));
    expect(logs.join(), allOf(contains('diagnosis'), isNot(contains('fever')), isNot(contains(key))));
  });

  test('medicine suggestions: the diagnosis and allergies go, the reply is read, and the right model is asked', () async {
    await startServer();
    replies = [
      (200, message({
        'salts': [{'salt': 'Paracetamol 650 mg', 'dose': '1-0-1', 'days': 3, 'for': 'Fever', 'why': 'Suits asthma.'}],
        'avoid': [{'name': 'Ibuprofen', 'why': 'Allergy'}],
        'cautions': [], 'diets': ['Fever', 'Made up'], 'moves': [], 'ask': ['Any liver disease?'], 'basis': 'The diagnosis.',
      })),
    ];
    final sick = Patient(id: 'p', name: 'Rahul Verma', phone: '9812345678', age: 34, ageOn: DateTime(2026), sex: 'Male',
        allergies: ['Painkillers (NSAIDs)'], illnesses: ['Asthma']);
    final visit = Visit(id: 'v', patientId: 'p', date: DateTime(2026, 12, 19), diagnosis: 'Dengue')..toggleComplaint('Fever');
    final r = RxIdeas.fromJson(await app().ask(AssistantTask.prescription, prescriptionInput(visit, sick, [])));
    expect((r.salts.single.dose, r.avoid.single.name, r.ask.single), ('1-0-1', 'Ibuprofen', 'Any liver disease?'));
    final body = seen.single.$2, sent = body['messages'][0]['content'] as String;
    expect(body['model'], 'claude-opus-5-5');
    expect(sent, allOf(contains('Dengue'), contains('Asthma'), contains('Painkillers (NSAIDs)'), isNot(contains('Rahul'))));
  });

  test('notes and summaries come back in the form the app reads', () async {
    await startServer();
    expect((await app().ask(AssistantTask.summary, summaryInput(p, [], DateTime(2026, 12, 19))))['summary'], 'ठीक है');
    replies = [
      (200, message({
        'complaints': [{'name': 'Fever', 'duration': '3 days'}],
        'vitals': [{'name': 'BP', 'value': '120/80'}, {'name': 'Pulse', 'value': ' '}],
        'examination': ['Throat red'],
      })),
    ];
    final d = NoteDraft.fromJson(await app().ask(AssistantTask.notes, notesInput('Rahul BP 120/80', p)));
    expect([d.vitals, d.exam, d.complaints.single.duration], [{'BP': '120/80'}, ['Throat red'], '3 days']);
    final (headers, body) = seen.last;
    expect((body['model'], body['fallbacks'], headers.value('anthropic-beta')), ('claude-haiku-5-5', null, null));
  });

  test('every object in the reply shapes is closed, as Claude requires', () {
    void walk(Object? s) {
      if (s is Map) {
        if (s['type'] == 'object') {
          expect(s['additionalProperties'], false);
          expect(s['required'], (s['properties'] as Map).keys);
        }
        s.values.forEach(walk);
      }
    }

    tasks.values.map((t) => t.schema).forEach(walk);
    final labels = ((tasks['notes']!.schema['properties']['vitals']['items'] as Map)['properties'] as Map)['name']['enum'];
    expect(labels, vitalLabels);
  });

  test('strangers get nothing, and Claude is never called for them', () async {
    await startServer();
    expect(await problem(app('wrong').check()), contains('access code'));
    expect(await problem(app().ask(AssistantTask.summary, {'name': 'Rahul'})), contains('could not answer'));
    final client = HttpClient();
    addTearDown(client.close);
    Future<HttpClientResponse> send(String origin, {String method = 'POST', bool withCode = true}) async {
      final r = await client.openUrl(method, Uri.parse('http://127.0.0.1:${server.port}/ask'));
      r.headers.set('origin', origin);
      if (withCode) r.headers.set('authorization', 'Bearer $code');
      return r.close();
    }

    for (final o in ['https://example.com', 'http://localhost.example.com', 'null']) {
      final r = await send(o);
      expect((r.statusCode, r.headers.value('access-control-allow-origin')), (403, null), reason: o);
    }
    final ours = await send('http://localhost:8123', method: 'OPTIONS', withCode: false);
    expect((ours.statusCode, ours.headers.value('access-control-allow-origin')), (200, 'http://localhost:8123'));
    expect(seen, isEmpty);
  });

  test('each failure is explained, and only a busy Claude is asked again', () async {
    await startServer();
    Future<String> ask() => problem(app().ask(AssistantTask.summary, {}));
    for (final (reply, words, calls) in [
      (error(401, 'authentication_error'), 'did not accept the key', 1),
      (error(402, 'billing_error'), 'no credit', 1),
      (error(429, 'rate_limit_error', 'enforced_spend_limit_reached'), 'spending limit', 1),
      (error(400, 'invalid_request_error'), 'could not answer', 1),
      (error(529, 'overloaded_error'), 'busy', 3),
      ((200, message({'summary': 'part'}, stop: 'refusal')), 'declined', 1),
      ((200, message({'summary': 'part'}, stop: 'max_tokens')), 'could not answer', 1),
    ]) {
      seen.clear();
      replies = [reply];
      expect(await ask(), contains(words));
      expect(seen.length, calls, reason: words);
    }
    replies = [error(529, 'overloaded_error'), (200, message({'summary': 'fine'}))];
    expect((await app().ask(AssistantTask.summary, {}))['summary'], 'fine');
    await claude.close(force: true);
    expect(await ask(), contains('could not reach Claude'));
    final client = app();
    await server.stop();
    expect(await problem(client.check()), contains('not running'));
  });

  test('a slow Claude, a missing key and the daily limit', () async {
    await startServer(patience: const Duration(milliseconds: 300));
    replies = [(0, {})];
    expect(await problem(app().ask(AssistantTask.summary, {})), contains('too long'));
    await startServer(claudeKey: null);
    expect(await app().check(), isFalse);
    expect(await problem(app().ask(AssistantTask.summary, {})), contains('no Claude key'));
    replies = [(200, message({'summary': 'x'}))];
    await startServer(limit: 1);
    expect(await app().check(), isTrue);
    await app().ask(AssistantTask.summary, {});
    expect(await problem(app().ask(AssistantTask.summary, {})), contains("Today's limit"));
  });

  test('the key check says what is wrong', () async {
    await startServer();
    expect(await server.checkKey(), isNull);
    replies = [error(401, 'authentication_error')];
    expect(await server.checkKey(), contains('did not accept'));
  });

  test('each call records the model that answered, and failures name the one asked', () async {
    await startServer();
    final store = MemoryStore(), a = AppState(store, assistant: app());
    await a.load();
    String read(Map<String, dynamic> j) => j['summary'] as String;
    final (_, id) = await a.askAssistant(AssistantTask.summary, {}, read);
    expect(callText(a.assistantCall(id)!), 'Claude Opus 4.8 · 0 s · 15 tokens');
    expect(logs.last, contains('claude-opus-4-8'));
    replies = [error(401, 'authentication_error')];
    await problem(a.askAssistant(AssistantTask.summary, {}, read));
    final again = AppState(store);
    await again.load();
    expect(again.assistantCalls.map(callText), ['Claude Sonnet 5.5 · 0 s', 'Claude Opus 4.8 · 0 s · 15 tokens']);
    expect(again.assistantCalls.first['error'], contains('did not accept the key'));
    expect(callText({'practice': true}), contains('no model called'));
    expect(modelName('claude-haiku-5-5'), 'Claude Haiku 5.5');
  });

  test('the connection is remembered, and can be undone', () async {
    final store = MemoryStore(), a = AppState(store);
    await a.load();
    expect(a.assistant.practice, isTrue);
    await a.saveServer(ClaudeAssistant(Uri.parse('http://127.0.0.1:8787/'), code));
    final b = AppState(store);
    await b.load();
    expect((b.assistant.practice, '${b.server!.server}', b.server!.accessCode), (false, 'http://127.0.0.1:8787/', code));
    await b.saveServer(null);
    final c = AppState(store);
    await c.load();
    expect(c.assistant.practice, isTrue);
  });

  test('a server on another computer must use an encrypted address', () {
    expect(ClaudeAssistant.address(' http://127.0.0.1:8787 '), Uri.parse('http://127.0.0.1:8787/'));
    expect(ClaudeAssistant.address('https://clinic.example'), isNotNull);
    for (final x in ['http://192.168.1.5:8787', 'ftp://localhost', '127.0.0.1:8787', 'nonsense', '']) {
      expect(ClaudeAssistant.address(x), isNull, reason: x);
    }
  });
}
