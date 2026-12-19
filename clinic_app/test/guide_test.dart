import 'package:clinic_app/app_state.dart';
import 'package:clinic_app/guide.dart';
import 'package:clinic_app/lock.dart';
import 'package:clinic_app/models.dart';
import 'package:clinic_app/references.dart';
import 'package:clinic_app/rules.dart';
import 'package:clinic_app/rx_checks.dart';
import 'package:clinic_app/screens/settings.dart';
import 'package:clinic_app/screens/template.dart';
import 'package:clinic_app/screens/visit.dart';
import 'package:clinic_app/seed.dart';
import 'package:clinic_app/store.dart';
import 'package:clinic_app/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final now = DateTime(2026, 12, 19);
Patient person({int age = 40, String sex = 'Male', List<String> ill = const [], String regular = ''}) => Patient(
    id: 'p', name: 'Test', phone: '9800000000', age: age, ageOn: now, sex: sex, allergyStatus: noneKnown, illnesses: ill, regularMedicines: regular);
Medicine med(String salt) => Medicine(id: salt, salt: salt, form: formInName(salt), allergyGroup: groupInName(salt) ?? '');
RxItem line(String salt, String dose, [int days = 5]) => RxItem(medicine: med(salt), dose: dose, days: days);
RxItem own(String salt, String words) => RxItem(medicine: med(salt), own: true, ownEn: words);
Visit visit(List<RxItem> rx) => Visit(id: 'v', patientId: 'p', date: now, diagnosis: 'Fever', rx: rx);

void main() {
  test('every guide has a source, and one-tap doses stay within the limit', () {
    for (final g in drugGuides.values) {
      expect(g.sources, isNotEmpty, reason: g.name);
      expect(g.sources.every((s) => s.url.startsWith('https://')), isTrue);
      for (final d in g.doses.where((d) => d.pattern.isNotEmpty)) {
        final units = d.pattern.split('-').map(int.parse).reduce((a, b) => a + b);
        expect(d.mg, greaterThan(0), reason: g.name);
        if (g.maxMg > 0) expect(units * d.mg, lessThanOrEqualTo(g.maxMg), reason: '${g.name} ${d.use}');
      }
    }
  });

  test('the medicines the doctor listed all have a guide', () {
    for (final x in [
      'Amoxicillin 500 mg', 'Ceftriaxone 1 g injection', 'Sulfamethoxazole 800 mg + Trimethoprim 160 mg', 'Co-trimoxazole 960 mg',
      'Azithromycin 500 mg', 'Ciprofloxacin 500 mg', 'Doxycycline 100 mg', 'Paracetamol 500 mg', 'Ibuprofen 400 mg',
      'Diclofenac sodium 50 mg', 'Naproxen 250 mg', 'Aspirin 75 mg', 'Etodolac 400 mg', 'Morphine sulfate 10 mg',
      'Carbamazepine 200 mg', 'Lamotrigine 25 mg', 'Phenytoin sodium 100 mg', 'Allopurinol 100 mg',
      'Chlorpheniramine maleate 4 mg', 'Levocetirizine 5 mg', 'Lignocaine 2% injection', 'Chlorhexidine gluconate mouthwash 0.2%',
      'Nimesulide 100 mg', 'Vitamin D3 60,000 IU',
    ]) {
      expect(guideIsWhole(med(x)), isTrue, reason: x);
    }
    expect(readyDoses(med('Sulfamethoxazole 800 mg + Trimethoprim 160 mg')).single.pattern, '1-0-1');
    expect(readyDoses(med('Amoxicillin 250 mg')), isEmpty, reason: 'the reference dose is for another strength');
    expect(readyDoses(med('Amoxicillin 500 mg + Clavulanic acid 125 mg')), isEmpty);
    expect(guidesFor(med('Telmisartan 40 mg')), isEmpty);
  });

  test('reads the daily amount from words, and admits when it cannot', () {
    expect({
      for (final x in [
        '1 tablet twice a day for 5 days', '2 tablets every 6 hours', '1 tablet only when needed, at least 6 hours apart',
        '1 tablet morning and night for 2 weeks', 'one capsule daily', '1-0-1 for 5 days', '1 tablet tds',
        '1 tablet every 4 to 6 hours', '1 tablet once a week', '1 or 2 tablets a day', '5 ml twice a day', 'as before',
      ])
        x: unitsIn(x)
    }, {
      '1 tablet twice a day for 5 days': 2, '2 tablets every 6 hours': 8, '1 tablet only when needed, at least 6 hours apart': 4,
      '1 tablet morning and night for 2 weeks': 2, 'one capsule daily': 1, '1-0-1 for 5 days': 2, '1 tablet tds': 3,
      '1 tablet every 4 to 6 hours': 6, '1 tablet once a week': null, '1 or 2 tablets a day': null, '5 ml twice a day': null,
      'as before': null,
    });
  });

  test('paracetamol hidden in a cold tablet is found and added up, and the doctor can override', () {
    final v = visit([own('Paracetamol 650 mg', '2 tablets 3 times a day'), line('Paracetamol 500 mg + Caffeine 30 mg', '1-1-1')]);
    final p = person(), found = rxChecks(v, p);
    expect(found.map((c) => c.id), containsAll([startsWith('dup:paracetamol'), 'max:paracetamol:5,400 mg']));
    final d = DoctorProfile(name: 'A', qualifications: 'MBBS', registration: '1');
    expect(prescriptionBlocks(v, p, d), hasLength(2));
    v.checksKept.addAll(found.map((c) => c.id));
    expect(prescriptionBlocks(v, p, d), isEmpty);
    expect(regulatoryNotes(v, p).join(), contains('You chose to keep it'));
    v.rx.first.ownEn = '2 tablets 4 times a day';
    expect(prescriptionBlocks(v, p, d).single, contains('6,700 mg'), reason: 'a new dose asks again');
    v
      ..checksKept.clear()
      ..status = VisitStatus.done;
    expect(prescriptionBlocks(v, p, d), isEmpty, reason: 'an old prescription can be printed again');
  });

  test('finds the listed interactions, also with regular medicines', () {
    String of(List<String> salts, [String regular = '']) =>
        rxChecks(visit([for (final s in salts) line(s, '1-0-0')]), person(regular: regular)).map((c) => '${c.decide}:${c.text}').join('\n');
    expect(of(['Ciprofloxacin 500 mg', 'Tizanidine 2 mg']), contains('true:Ciprofloxacin 500 mg with Tizanidine 2 mg'));
    expect(of(['Tizanidine 2 mg'], 'Ciprofloxacin 500 mg'), contains('ciprofloxacin'));
    expect(of(['Co-trimoxazole 960 mg'], 'Warfarin 5 mg'), contains('Bleeding risk'));
    expect(of(['Ibuprofen 400 mg', 'Naproxen 250 mg']), contains('true:Two anti-inflammatory'));
    expect(of(['Ibuprofen 400 mg'], 'Aspirin 75 mg'), contains('ibuprofen and aspirin'));
    expect(of(['Ibuprofen 400 mg'], 'Telmisartan 40 mg'), startsWith('false:'));
    expect(of(['Paracetamol 650 mg', 'Cetirizine 10 mg', 'Pantoprazole 40 mg', 'Amoxicillin 500 mg'], 'Metformin 500 mg'), isEmpty);
  });

  test('the ready templates raise no warning that stops printing', () {
    for (final t in draftTemplates()) {
      expect(openChecks(visit(t.rx), person()), isEmpty, reason: t.name);
    }
  });

  test('guide notes follow age, illness and sex', () {
    expect(patientNotes(med('Ibuprofen 400 mg'), person(age: 70, ill: ['Kidney disease', 'High BP']), now), hasLength(3));
    expect(patientNotes(med('Doxycycline 100 mg'), person(sex: 'Female', age: 25), now).single, contains('pregnant'));
    expect(patientNotes(med('Paracetamol 500 mg'), person(), now), isEmpty);
  });

  test('every ready diagnosis has a reference', () {
    for (final d in diagnosisList) {
      expect(referencesFor(d), isNotEmpty, reason: d);
    }
    expect(referencesFor('Urinary tract infection (N39.0)').single.name, startsWith('ICMR'));
    expect(referencesFor('Something rare'), isEmpty);
  });

  Future<AppState> start() async {
    final app = AppState(MemoryStore());
    await app.load();
    await app.addSamples();
    return app;
  }

  Future<void> show(WidgetTester t, AppState app, Widget page, {double width = 1400}) async {
    t.view
      ..physicalSize = Size(width, 30000)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(LockScope(lock: AppLock(MemoryStore()), child: AppScope(state: app, child: MaterialApp(theme: appTheme(), home: page))));
    await t.pumpAndSettle();
  }

  testWidgets('shows the guide on the visit; what was added can be removed', (t) async {
    final app = await start();
    final v = app.startVisit('sample-2');
    await show(t, app, VisitScreen(v.id));
    Future<void> tap(Finder f) async {
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap(find.widgetWithText(OutlinedButton, 'Acidity'));
    expect(v.rx.single.medicine.salt, 'Pantoprazole 40 mg');
    expect(v.diets, ['Acidity']);
    expect(find.textContaining('Trade-off: '), findsOneWidget);
    expect(find.textContaining('40 mg a day at most'), findsOneWidget);
    await tap(find.text('How to take it, who should avoid it, references'));
    expect(find.text('US prescribing label, DailyMed'), findsOneWidget);
    await tap(find.text('1-0-1'));
    expect(find.textContaining('Change it, or keep it'), findsOneWidget);
    await tap(find.text('Keep it'));
    expect(openChecks(v, app.patients[v.patientId]!), isEmpty);

    await tap(find.text('Remove what was added'));
    expect([v.rx.length, v.diets.length, v.moves.length, v.advice.length], [0, 0, 0, 0]);
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('a diagnosis shows references and can be removed, and an unfinished visit too', (t) async {
    final app = await start();
    final v = app.startVisit('sample-2')..diagnosis = 'Type 2 diabetes (E11.9)';
    await show(t, app, Builder(builder: (c) => TextButton(onPressed: () => push(c, VisitScreen(v.id)), child: const Text('go'))));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(find.text('ICMR treatment workflow: Type 2 diabetes'), findsOneWidget);
    await t.tap(find.text('Remove diagnosis'));
    await t.pumpAndSettle();
    expect(v.diagnosis, '');
    await t.tap(find.text('Remove this visit'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Remove'));
    await t.pumpAndSettle();
    expect(app.visits.containsKey(v.id), isFalse);
    expect(find.text('go'), findsOneWidget);
    expect(await app.store.all('visit'), isNot(contains(v.id)));
  });

  testWidgets('a template opens in full, can be edited, keeps earlier copies and comes back after deletion', (t) async {
    final app = await start();
    await show(t, app, const SettingsScreen());
    Future<void> tap(Finder f) async {
      await t.tap(f);
      await t.pumpAndSettle();
    }

    Future<void> type(String label, String text) async {
      await t.enterText(find.descendant(of: find.widgetWithText(Field, label), matching: find.byType(TextField)), text);
      await t.pumpAndSettle();
    }

    await tap(find.text('Acidity'));
    expect(find.text('PANTOPRAZOLE 40 MG'), findsOneWidget);
    expect(find.text(dietText['Acidity']!.$1), findsOneWidget);
    await type('Acidity, in English', 'Eat small meals.');
    await type('Advice', 'Come back in 2 weeks.');
    await tap(find.text('Save template'));

    final now = app.templates['t06']!;
    expect(now.texts['diet:Acidity']!.first, 'Eat small meals.');
    expect(app.templateHistory['t06'], hasLength(1));

    // A visit takes the changed wording, and a visit from before keeps its own.
    final v = app.startVisit('sample-2');
    app.applyTemplate(v, now);
    expect(adviceText(v.texts, 'diet', 'Acidity')!.$1, 'Eat small meals.');
    expect(v.advice, 'Come back in 2 weeks.');

    await tap(find.text('Acidity'));
    await tap(find.textContaining('In use until'));
    expect(find.textContaining(dietText['Acidity']!.$1), findsOneWidget);
    await tap(find.text('Use this copy'));
    await tap(find.text('Save template'));
    expect(app.templates['t06']!.texts, isEmpty);
    expect(app.templateHistory['t06'], hasLength(2));
    expect(adviceText(v.texts, 'diet', 'Acidity')!.$1, 'Eat small meals.');

    await app.removeTemplate('t06');
    await t.pumpAndSettle();
    await tap(find.bySemanticsLabel('Bring back Acidity'));
    expect(app.templates['t06']!.name, 'Acidity');

    await tap(find.text('Add a template'));
    await tap(find.text('Save template'));
    expect(find.text('Give the template a name.'), findsOneWidget);
    await type('Template name', 'Cough');
    await type('Add a medicine from your list', 'cetir');
    await tap(find.text('Add Cetirizine 10 mg'));
    await tap(find.text('Save template'));
    expect(app.templates.values.where((x) => x.name == 'Cough').single.rx.single.medicine.salt, 'Cetirizine 10 mg');

    final again = AppState(app.store);
    await again.load();
    expect(again.templateHistory['t06'], hasLength(3));
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('the new screens fit a phone', (t) async {
    final app = await start();
    final v = app.startVisit('sample-2')..diagnosis = 'Acute pharyngitis';
    app.addItems(v, [line('Sulfamethoxazole 800 mg + Trimethoprim 160 mg', '1-1-1'), line('Ibuprofen 400 mg', '1-1-1')]);
    await show(t, app, VisitScreen(v.id), width: 390);
    expect(t.takeException(), isNull);
    for (final x in app.templates.values) {
      await show(t, app, TemplateScreen(key: ValueKey(x.id), existing: x), width: 390);
      expect(t.takeException(), isNull, reason: x.name);
    }
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('sample patients can be removed, real ones stay', (t) async {
    final app = await start();
    await app.savePatient(person());
    final v = app.startVisit('p')..status = VisitStatus.done;
    await app.flush(v);
    await app.removeSamples();
    expect(app.patients.keys, ['p']);
    expect(app.visits.values.map((v) => v.patientId).toSet(), {'p'});
    await app.removePatient('p');
    await app.removeVisit(v.id);
    expect(app.visits, hasLength(1), reason: 'a finished visit is part of the record');
  });
}
