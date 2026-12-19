import 'dart:convert';

import 'package:clinic_app/app_state.dart';
import 'package:clinic_app/assistant.dart';
import 'package:clinic_app/lock.dart';
import 'package:clinic_app/main.dart';
import 'package:clinic_app/models.dart';
import 'package:clinic_app/practice_assistant.dart';
import 'package:clinic_app/rules.dart';
import 'package:clinic_app/seed.dart';
import 'package:clinic_app/store.dart';
import 'package:clinic_app/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Replies with whatever it is given, like a backend that is down or returns nonsense.
class FakeAssistant implements Assistant {
  final Future<Map<String, dynamic>> Function() reply;
  FakeAssistant(this.reply);
  @override
  bool get practice => false;
  @override
  Future<Map<String, dynamic>> ask(AssistantTask task, Map<String, dynamic> input) => reply();
}

/// Asks the same question each time, claims proof at once, and keeps what it was sent.
class _Recorder implements Assistant {
  final List<Map<String, dynamic>> asked;
  _Recorder(this.asked);
  @override
  bool get practice => false;
  @override
  Future<Map<String, dynamic>> ask(AssistantTask task, Map<String, dynamic> input) async {
    asked.add(input);
    return {
      'redFlags': [], 'next': 'Examine', 'ruledOut': [], 'basis': 'x',
      'ask': [{'kind': 'Ask', 'question': 'What colour is the blood?', 'options': ['Bright red', 'Dark'], 'separates': 'Piles or not'}],
      'diagnoses': [
        {'name': 'Piles', 'rank': 'Most likely', 'certainty': 'Confirmed by tests', 'supports': 'a', 'against': 'b'},
      ],
      'tests': [{'name': 'Colonoscopy', 'step': 'Deeper', 'confirms': 'bowel cancer', 'meaning': 'm'}],
    };
  }
}

void main() {
  final day = DateTime(2026, 12, 19);
  Patient person({String name = 'Om Prakash Rao', List<String> allergies = const [noneKnown]}) => Patient(
      id: 'secret-id',
      name: name,
      phone: '9812345678',
      age: 34,
      ageOn: day,
      sex: 'Male',
      guardian: 'Sunita Rao',
      allergies: allergies,
      regularMedicines: 'Amlodipine, bought by Sunita');

  test('no name, phone, guardian or record number is ever in a request', () {
    final p = person();
    Visit visit(String id) => Visit(
          id: id,
          patientId: p.id,
          date: day,
          diagnosis: 'Fever, seen with Rao',
          note: 'OM PRAKASH came with Sunita. Call 98123 45678 or +91-9812345678, a@b.com. Aadhaar 1234 5678 9012. '
              'Temp 101, BP 120/80, sugar 110 since 10 days. Aroma is fine.',
          examNote: 'Prakash is pale',
        )
          ..toggleComplaint('Rao family fever')
          ..setComplaintTime('Rao family fever', 'since om fell');
    final sent = jsonEncode([visitInput(visit('secret-v1'), p, [visit('secret-v2')]), summaryInput(p, [visit('x')], day)]);
    for (final x in ['om', 'prakash', 'rao', 'sunita']) {
      expect(RegExp('\\b$x\\b', caseSensitive: false).hasMatch(sent), isFalse, reason: '$x in $sent');
    }
    for (final x in ['98123', '45678', 'a@b', '1234', '9012', 'secret']) {
      expect(sent.contains(x), isFalse, reason: x);
    }
    for (final x in ['Temp 101', 'BP 120/80', 'sugar 110 since 10 days', 'Aroma']) {
      expect(sent.contains(x), isTrue, reason: x);
    }
    expect(withoutIdentity('राम को बुखार, रामपुर से', person(name: 'राम')), '[removed] को बुखार, रामपुर से');
  });

  test('every sample reply can be read, and fits the lists in the app', () async {
    const a = PracticeAssistant();
    final tests = testGroups.values.expand((x) => x).toSet();
    for (final c in ['Chest pain', 'Sore throat', 'Burning urine', 'Fever', 'Loose motions', 'Acidity']) {
      final j = await a.ask(AssistantTask.diagnosis, {
        'complaints': [{'name': c}, {'name': 'Hair loss'}],
      });
      final s = Suggestions.fromJson(j);
      expect(s.redFlags, isNotEmpty, reason: c);
      expect(s.basis, contains('ignores: Hair loss'));
      final rx = await a.ask(AssistantTask.prescription, {
        'complaints': [{'name': c}],
      });
      final m = RxIdeas.fromJson(rx);
      expect(m.diets.length + m.moves.length, (rx['diets'] as List).length + (rx['moves'] as List).length);
      expect(tests.containsAll(s.tests.map((t) => t.name)), isTrue, reason: c);
      for (final x in m.salts) {
        final mine = findSalt(x.salt, draftMedicines()).exact;
        if (mine != null) expect(doseText(ideaItem(x, mine)).en, isNotEmpty, reason: x.salt);
      }
    }
    final none = await a.ask(AssistantTask.diagnosis, {'complaints': [{'name': 'Hair loss'}]});
    expect(Suggestions.fromJson(none).diagnoses, isEmpty);
  });

  test('an unusual dose is left empty, and a salt outside the list has no dose', () {
    final meds = draftMedicines();
    final para = findSalt('paracetamol  650mg', meds).exact!;
    final odd = ideaItem(const SaltIdea('Paracetamol 650 mg', '2-2-2', 99, ''), para);
    expect((odd.dose, odd.days, doseText(odd).en), ('', 0, ''));
    final other = findSalt('Paracetamol 500 mg', meds);
    expect((other.exact, other.other.single.salt), (null, 'Paracetamol 650 mg'));
    expect(doseText(ideaItem(const SaltIdea('Fosfomycin 3 g', '1-0-0', 1, ''), null)).en, isEmpty);
  });

  test('notes: durations, readings and "no" are understood', () async {
    final d = NoteDraft.fromJson(await const PracticeAssistant().ask(AssistantTask.notes, {
      'notes': 'Fever for 3 days, no vomiting and cough since 1 week. Temp 101.2, BP 130 / 80. Throat red',
    }));
    expect(d.complaints, [(name: 'Fever', duration: '3 days'), (name: 'Cough', duration: '1 week')]);
    expect(d.vitals, {'BP': '130/80', 'Temp °F': '101.2'});
    expect(d.exam, ['Throat red']);
  });

  Future<(AppState, MemoryStore, Future<void> Function(String))> open(WidgetTester t, String who,
      {double width = 1280, Assistant assistant = const PracticeAssistant()}) async {
    t.view
      ..physicalSize = Size(width, 900)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final store = MemoryStore(), app = AppState(store, assistant: assistant);
    await app.load();
    await app.addSamples();
    await t.pumpWidget(ClinicApp(state: app, lock: AppLock(MemoryStore())));
    Future<void> tap(String text) async {
      final f = find.text(text).first;
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap(who);
    return (app, store, tap);
  }

  /// Taps the button inside the suggestion that starts with [title].
  Future<void> take(WidgetTester t, String title, String action) async {
    final row = find.ancestor(of: find.textContaining(title), matching: find.byType(Row));
    final button = find.descendant(of: row.first, matching: find.text(action));
    await t.ensureVisible(button);
    await t.pumpAndSettle();
    await t.tap(button);
    await t.pumpAndSettle();
  }

  for (final width in const [1280.0, 390.0]) {
    testWidgets('suggestions change the visit only when taken, at ${width.toInt()} wide', (t) async {
      final (app, store, tap) = await open(t, 'Rahul Verma (sample)', width: width);
      await tap('Start visit');
      expect(find.text('Enter a complaint or a note first.'), findsOneWidget);
      await tap('Sore throat');
      expect(await store.all('aiLog'), isEmpty, reason: 'it never runs by itself');
      await tap('Suggest diagnosis');
      final v = app.openVisit('sample-3')!;
      expect(find.textContaining('Practice reply, made up'), findsOneWidget);
      expect(find.textContaining('Red flag:'), findsOneWidget);
      expect((v.diagnosis, v.rx.length, v.tests.length, v.diets.length), ('', 0, 0, 0));

      expect(find.textContaining('Paracetamol 650 mg ·'), findsNothing, reason: 'medicines come after the diagnosis');
      await take(t, 'Acute tonsillitis (J03.9) ·', 'Use');
      await tap('Suggest medicines');
      expect(find.text('Blocked: allergy to Penicillin.'), findsOneWidget);
      await take(t, 'Paracetamol 650 mg · 1-0-1, 3 days', 'Add');
      await take(t, 'Helps decide whether an antibiotic', 'Add');
      expect(v.diagnosis, 'Acute tonsillitis (J03.9)');
      expect(v.rx.map((r) => r.medicine.salt), ['Paracetamol 650 mg']);
      expect(v.tests, ['Throat swab']);
      expect(find.textContaining('The visit has changed'), findsNothing);
      await tap('Cough');
      expect(find.textContaining('The visit has changed'), findsNWidgets(2), reason: 'diagnosis and medicines');

      final log = (await store.all('aiLog')).values;
      expect(log.map((x) => x['taken']), unorderedEquals([
        ['diagnosis: Acute tonsillitis (J03.9)', 'test: Throat swab'],
        ['medicine: Paracetamol 650 mg'],
      ]));
      expect(jsonEncode([...log]), isNot(contains('Rahul')));
      await app.flush(v);
      await t.pumpAndSettle();
    });
  }

  testWidgets('answers and results go back to the assistant, and nothing is proved without a result', (t) async {
    final asked = <Map<String, dynamic>>[];
    final (app, store, tap) = await open(t, 'Imran Sheikh (sample)', assistant: _Recorder(asked));
    Future<void> type(String label, String text) async {
      final box = find.descendant(of: find.widgetWithText(Field, label), matching: find.byType(TextField));
      await t.ensureVisible(box);
      await t.enterText(box, text);
      await t.pumpAndSettle();
    }

    await tap('Start visit');
    await tap('Bleeding with stools');
    await tap('Suggest diagnosis');
    final v = app.openVisit('sample-2')!;
    expect(find.textContaining('Piles · Most likely · Clinical only'), findsOneWidget, reason: 'the reply claimed proof');
    await tap('Bright red');
    expect(v.answers, {'What colour is the blood?': 'Bright red'});
    await tap('Update diagnosis');
    expect(asked.last['answers'], [{'question': 'What colour is the blood?', 'answer': 'Bright red'}]);
    expect(find.text('Answered so far'), findsNothing, reason: 'this reply still shows the question');

    await take(t, 'Colonoscopy · for', 'Add');
    expect(find.textContaining('The visit has changed'), findsNothing);
    expect(find.textContaining('Waiting for: Colonoscopy'), findsOneWidget);
    await type('Result: Colonoscopy', 'Internal piles. Reported for Imran');
    await type('Another test the patient has a report for', 'Hb');
    await tap('Add');
    await tap('Update diagnosis');
    expect(asked.last['testResults'], [{'test': 'Colonoscopy', 'result': 'Internal piles. Reported for [removed]'}]);
    expect(asked.last['testsWaiting'], ['Hb']);
    expect(find.textContaining('Piles · Confirmed by tests'), findsOneWidget);
    await app.flush(v);
    expect(Visit.fromJson((await store.all('visit'))[v.id]!).reported.keys, ['Colonoscopy']);
    await t.pumpAndSettle();
  });

  test('a test ordered last time can get its result at the next visit', () {
    final p = person(), last = Visit(id: 'a', patientId: 'p', date: DateTime(2026, 12, 10), tests: ['CBC', 'Urine culture'],
        results: {'CBC': 'Hb 9 g/dL'}, answers: {'Any fever?': 'No'}, status: VisitStatus.done);
    final v = Visit(id: 'b', patientId: 'p', date: DateTime(2026, 12, 12), tests: ['PSA']);
    expect(testsToReport(v, [last]), ['Urine culture', 'PSA']);
    v.results['Urine culture'] = 'E. coli, sensitive to nitrofurantoin';
    final sent = visitInput(v, p, [last]);
    expect(sent['testsWaiting'], ['PSA']);
    expect((sent['testResults'] as List).single['test'], 'Urine culture');
    expect((sent['pastVisits'] as List).single, containsPair('testResults', [{'test': 'CBC', 'result': 'Hb 9 g/dL'}]));
  });

  testWidgets('a salt outside the list needs a written dose; a child gets no medicines', (t) async {
    final (app, _, tap) = await open(t, 'Meena Joshi (sample)');
    await tap('Start visit');
    await tap('Burning urine');
    await tap('Suggest medicines');
    await tap('Add salt only');
    final v = app.openVisit('sample-1')!;
    expect(v.rx.single.medicine.salt, 'Fosfomycin 3 g');
    expect(prescriptionBlocks(v, app.patients['sample-1']!, app.profile), contains('Complete the dose for Fosfomycin 3 g.'));
    await tap('← Back');
    await tap('← Today');
    await tap('Arjun Das (sample)');
    await tap('Start visit');
    await tap('Fever');
    await tap('Suggest diagnosis');
    expect(find.textContaining('Medicine suggestions are off for patients under 18.'), findsOneWidget);
    expect(find.text('Suggest medicines'), findsNothing);
    expect(find.textContaining('For fever and body ache.'), findsNothing);
    await app.flush(v);
    await app.flush(app.openVisit('sample-4')!);
    await t.pumpAndSettle();
  });

  testWidgets('notes fill in only what the doctor keeps', (t) async {
    final (app, _, tap) = await open(t, 'Imran Sheikh (sample)');
    await tap('Start visit');
    final box = find.descendant(
        of: find.ancestor(of: find.text('Notes'), matching: find.byType(Column)).first, matching: find.byType(TextField));
    await t.enterText(box.first, 'Fever for 3 days and headache. BP 80/130');
    await t.pumpAndSettle();
    await tap('Fill in the visit from these notes');
    final v = app.openVisit('sample-2')!;
    expect(v.complaints, isEmpty);
    await t.tap(find.text('Headache').last);
    await t.pumpAndSettle();
    await tap('Fill these in');
    expect((v.complaintText, v.vital('BP')), ('Fever (3 days)', '80/130'));
    expect(find.textContaining('Check BP: 80/130.'), findsOneWidget, reason: 'filled-in readings are checked too');
    await app.flush(v);
    await t.pumpAndSettle();
  });

  testWidgets('a summary is saved only after the doctor says so, and survives editing the patient', (t) async {
    final (app, store, tap) = await open(t, 'Rahul Verma (sample)');
    await tap('Draft a summary');
    expect(app.patients['sample-3']!.summary, isEmpty);
    await tap('Save summary');
    expect(app.patients['sample-3']!.summary, contains('Allergy: Penicillin.'));
    await tap('Edit details');
    await tap('Save changes');
    expect(Patient.fromJson((await store.all('patient'))['sample-3']!).summary, contains('Gastritis'));
  });

  testWidgets('Settings lists the model calls', (t) async {
    final (_, _, tap) = await open(t, 'Rahul Verma (sample)');
    await tap('Draft a summary');
    await tap('← Today');
    await tap('Settings');
    expect(find.text('Practice reply, no model called'), findsOneWidget);
    expect(find.textContaining('Summary · '), findsOneWidget);
  });

  for (final (name, reply) in <(String, Future<Map<String, dynamic>> Function())>[
    ('fails', () async => throw StateError('offline')),
    ('returns nonsense', () async => {'diagnoses': 'x'}),
  ]) {
    testWidgets('the visit carries on when the assistant $name', (t) async {
      final (app, _, tap) = await open(t, 'Imran Sheikh (sample)', assistant: FakeAssistant(reply));
      await tap('Start visit');
      await tap('Fever');
      await tap('Suggest diagnosis');
      expect(find.textContaining('No reply from the assistant'), findsOneWidget);
      expect(find.text('Suggest diagnosis'), findsOneWidget);
      expect(app.openVisit('sample-2')!.complaints, ['Fever']);
      await app.flush(app.openVisit('sample-2')!);
      await t.pumpAndSettle();
    });
  }
}
