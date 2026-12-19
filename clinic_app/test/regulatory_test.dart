import 'dart:io';

import 'package:clinic_app/app_state.dart';
import 'package:clinic_app/banned.dart';
import 'package:clinic_app/generics.dart';
import 'package:clinic_app/lock.dart';
import 'package:clinic_app/main.dart';
import 'package:clinic_app/medicine_list.dart';
import 'package:clinic_app/models.dart';
import 'package:clinic_app/regulatory.dart';
import 'package:clinic_app/rules.dart';
import 'package:clinic_app/store.dart';
import 'package:clinic_app/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  RegAlert? check(String salt, {int? age = 40, String form = 'tablet'}) =>
      regAlert(Medicine(id: 'm', salt: salt, form: form), age: age);
  void expectRuling(String salt, Ruling? ruling, {String? no, int age = 40}) {
    final a = check(salt, age: age);
    expect(a?.ruling, ruling, reason: '$salt: ${a?.text}');
    if (no != null) expect(a!.notification, no, reason: salt);
  }

  test('every notification is there, and recognises its own wording', () {
    expect({for (final e in bannedCombinations.entries) e.key: e.value.length},
        {'2018-09-07': 324, '2019-01-11': 80, '2024-08-02': 156, '2026-06-11': 16});
    for (final MapEntry(key: date, value: list) in bannedCombinations.entries) {
      for (final MapEntry(key: no, value: name) in list.entries) {
        final all = regAlerts(Medicine(id: 'm', salt: name), age: 40);
        expect(all.where((a) => a.notification == 'S.O. $no(E)' && a.date == date), isNotEmpty, reason: '$no $name');
      }
    }
    expect(bannedCombinations['2018-09-07']!.keys, isNot(contains(4616)), reason: 'rescinded in 2019');
  });

  test('the four examples from the specification', () {
    expectRuling('Phenylephrine 5 mg + Paracetamol 325 mg + Levocetirizine 2.5 mg + Menthol 1 mg', Ruling.prohibited, no: 'S.O. 3389(E)');
    expectRuling('S(+)-Etodolac 300 mg + Paracetamol 325 mg tablet', Ruling.prohibited, no: 'S.O. 3284(E)');
    expectRuling('Etodolac 400 mg + Paracetamol 325 mg tablet', Ruling.verify, no: 'S.O. 3284(E)');
    expectRuling('Nimesulide 200 mg immediate release tablet', Ruling.prohibited, no: 'S.O. 6091(E)');
    expectRuling('Nimesulide 200 mg tablet', Ruling.verify, no: 'S.O. 6091(E)');
    for (final ok in ['Nimesulide 200 mg SR tablet', 'Nimesulide Tablets 100 mg', 'Nimesulide 1% gel']) {
      expectRuling(ok, null);
    }
    const cold = 'Chlorpheniramine Maleate 2 mg + Phenylephrine Hydrochloride 5 mg syrup';
    expectRuling(cold, Ruling.notForPatient, no: 'S.O. 4595(E)', age: 3);
    expectRuling(cold, null, age: 4);
    expect(check(cold, age: null)!.ruling, Ruling.conditions, reason: 'no patient yet');
  });

  test('the exact combination is needed, however it is written', () {
    for (final (name, no) in const [
      ('Paracetamol 500 mg and cetirizine hydrochloride 5 mg and phenylephrine 10 mg oral tablet', 'S.O. 3385(E)'),
      ('Phenylephrine + Acetaminophen + Cetirizine', 'S.O. 3385(E)'),
      ('Amoxycillin 250 mg, Dicloxacillin 250 mg Capsules', 'S.O. 4423(E)'),
    ]) {
      expectRuling(name, Ruling.prohibited, no: no);
    }
    // Single ingredients and close relatives stay available.
    for (final ok in const [
      'Paracetamol 650 mg', 'Phenylephrine 10 mg', 'Levocetirizine 5 mg', 'Menthol', 'Etodolac 400 mg', 'Cetirizine 10 mg',
      'Amoxicillin 500 mg + Clavulanic acid 125 mg tablet', 'Aceclofenac 100 mg + Paracetamol 325 mg tablet',
      'Cilnidipine 10 mg + Metoprolol succinate 50 mg tablet', 'Metformin 500 mg + Glimepiride 1 mg tablet',
      'Telmisartan 40 mg + Hydrochlorothiazide 12.5 mg tablet', 'Paracetamol 500 mg + Caffeine 30 mg + Phenylephrine 5 mg + '
          'Chlorpheniramine 2 mg tablet', 'Sulfamethoxazole 400 mg and trimethoprim 80 mg oral tablet',
    ]) {
      expectRuling(ok, null);
    }
  });

  test('strength, form and release count, and missing details ask for a check', () {
    expectRuling('Metformin 850 mg + Pioglitazone 15 mg tablet', Ruling.prohibited, no: 'S.O. 4481(E)');
    expectRuling('Metformin 500 mg + Pioglitazone 15 mg tablet', null);
    expectRuling('Metformin + Pioglitazone', Ruling.verify);
    expectRuling('Pioglitazone 30 mg + Metformin 500 mg tablet', Ruling.verify, no: 'S.O. 4479(E)');
    expectRuling('Diclofenac 75 mg + Paracetamol 150 mg injection', Ruling.prohibited, no: 'S.O. 4421(E)');
    expectRuling('Diclofenac 50 mg + Paracetamol 325 mg tablet', null);
    expectRuling('Aceclofenac SR 200 mg + Paracetamol 325 mg tablet', Ruling.prohibited, no: 'S.O. 4420(E)');
    expectRuling('Nimesulide 100 mg + Paracetamol 325 mg dispersible tablet', Ruling.prohibited, no: 'S.O. 2394(E)');
    expectRuling('Dextromethorphan + Levocetirizine + Zinc sulfate', Ruling.verify, no: 'S.O. 4589(E)');
  });

  test('conditions, single medicines and ages', () {
    expectRuling('Glimepiride 1 mg + Pioglitazone 15 mg + Metformin 500 mg tablet', Ruling.conditions, no: 'S.O. 4711(E)');
    expectRuling('Paracetamol 500 mg + Prochlorperazine 5 mg tablet', Ruling.conditions, no: 'S.O. 4710(E)');
    expectRuling('Paracetamol 500 mg + Prochlorperazine 5 mg tablet', Ruling.notForPatient, age: 17);
    expectRuling('Nimesulide Tablets 100 mg', Ruling.notForPatient, no: 'G.S.R. 82(E)', age: 11);
    expectRuling('Nimesulide Tablets 100 mg', null, age: 12);
    expectRuling('Rosiglitazone 4 mg tablet', Ruling.prohibited, no: 'G.S.R. 910(E)');
    expectRuling('Gatifloxacin 0.3% eye drops', null);
    expectRuling('Gatifloxacin 400 mg tablet', Ruling.prohibited);
    expectRuling('Buclizine 25 mg tablet', Ruling.conditions, no: 'S.O. 6161(E)');
  });

  test('nothing the government itself sells is blocked for an adult', () {
    final blocked = genericNames.where((n) => check(n)?.blocks ?? false).toList();
    expect(blocked, isEmpty);
  });

  test('a banned medicine cannot be added, not even by a template, and printing stops', () async {
    final app = AppState(MemoryStore());
    await app.load();
    Patient p(int age) => Patient(id: 'p$age', name: 'T', phone: '9800000000', age: age, ageOn: DateTime.now(), sex: 'Male',
        allergies: [noneKnown]);
    for (final age in [3, 40]) {
      await app.savePatient(p(age));
    }
    final bad = RxItem(medicine: Medicine(id: 'b', salt: 'Cetirizine 5 mg + Phenylephrine 10 mg tablet'), own: true, ownEn: 'x');
    final cold = RxItem(
        medicine: Medicine(id: 'c', salt: 'Chlorpheniramine 2 mg + Phenylephrine 5 mg syrup', form: 'other'), own: true, ownEn: 'x');
    final adult = app.startVisit('p40'), child = app.startVisit('p3');
    final r = app.applyTemplate(adult, Template(id: 't', name: 'T', rx: [bad, cold]));
    expect(r.added, ['Chlorpheniramine 2 mg + Phenylephrine 5 mg syrup']);
    expect(r.blocked.single, allOf(contains('S.O. 3386(E)'), contains('02-08-2024')));
    expect(app.addItems(child, [cold]).blocked.single, contains('below four years'));

    // One that was on the visit already, such as from before the rule, is caught before printing.
    final d = DoctorProfile(name: 'A', qualifications: 'B', registration: 'C');
    adult
      ..diagnosis = 'Cold'
      ..rx = [bad, RxItem(medicine: Medicine(id: 'n', salt: 'Nimesulide 200 mg tablet'), own: true, ownEn: 'x')];
    expect(prescriptionBlocks(adult, app.patients['p40']!, d).single, startsWith('Remove Cetirizine 5 mg + Phenylephrine'));
    expect(regulatoryNotes(adult, app.patients['p40']!).single, contains('Regulatory status needs verification'));
    await app.flush(adult);
    await app.flush(child);
  });

  for (final width in const [1280.0, 390.0]) {
    testWidgets('the alert shows in search and stops the medicine, at ${width.toInt()} wide', (t) async {
      t.view
        ..physicalSize = Size(width, 900)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final app = AppState(MemoryStore());
      await app.load();
      app.extraNames = readMedicineList(File('../medicine-list/$medicineListFile').readAsStringSync())!;
      await app.addSamples();
      await t.pumpWidget(ClinicApp(state: app, lock: AppLock(MemoryStore())));
      Future<void> tap(Finder f) async {
        await t.ensureVisible(f.first);
        await t.pumpAndSettle();
        await t.tap(f.first);
        await t.pumpAndSettle();
      }

      await tap(find.text('Rahul Verma (sample)'));
      await tap(find.text('Start visit'));
      final box = find.descendant(
          of: find.byWidgetPredicate((w) => w is Field && w.label == 'Find a medicine by salt or brand'),
          matching: find.byType(TextField));
      await t.ensureVisible(box);
      await t.enterText(box, 'levocetirizine phenylephrine paracetamol');
      await t.pumpAndSettle();
      expect(find.textContaining('Prohibited in India.'), findsWidgets);
      expect(find.textContaining('S.O. 3388(E), dated 02-08-2024'), findsWidgets);
      await tap(find.textContaining('levocetirizine 2.5 mg'));
      expect(find.textContaining('was not added. Prohibited in India.'), findsOneWidget);
      final v = app.openVisit('sample-3')!;
      expect(v.rx, isEmpty);
      await app.flush(v);
      await t.pumpAndSettle();
    });
  }
}
