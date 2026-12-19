import 'package:clinic_app/app_state.dart';
import 'package:clinic_app/generics.dart';
import 'package:clinic_app/lock.dart';
import 'package:clinic_app/main.dart';
import 'package:clinic_app/models.dart';
import 'package:clinic_app/rules.dart';
import 'package:clinic_app/store.dart';
import 'package:clinic_app/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the government list is whole and has no repeats', () {
    expect(genericNames.length, 2107);
    expect(genericNames.map((n) => n.toLowerCase()).toSet().length, genericNames.length);
    expect(genericNames.where((n) => n.trim() != n || n.length < 5), isEmpty);
  });

  test('the search needs three letters, matches every word, and leaves out what the doctor has', () async {
    final a = AppState(MemoryStore());
    await a.load();
    expect(a.findGenerics('me'), isEmpty);
    expect(a.findGenerics('metformin glimepiride'), isNotEmpty);
    expect(a.findGenerics('metformin glimepiride'),
        everyElement(allOf(contains(RegExp('metformin', caseSensitive: false)), contains(RegExp('glimepiride', caseSensitive: false)))));
    expect(a.findGenerics('sulfadiazine'), isNotEmpty, reason: 'sulph and sulf are the same');
    const name = 'Azithromycin Tablets IP 250 mg';
    expect(a.findGenerics('azithromycin').first, startsWith('Azithromycin'));
    expect(a.findGenerics('azithromycin'), contains(name));
    expect(a.findGenerics('telmisartan').take(3), everyElement(isNot(contains(RegExp(r' and |\+')))),
        reason: 'plain telmisartan comes before its combinations');
    await a.saveMedicine(Medicine(id: 'z', salt: name));
    expect(a.findGenerics('azithromycin'), isNot(contains(name)));
  });

  test('allergy groups are read from names in the list', () {
    for (final (part, group) in const [
      ('Silver Sulphadiazine', 'Sulfa drugs'),
      ('Sulphacetamide Eye', 'Sulfa drugs'),
      ('Polmacoxib', 'Painkillers (NSAIDs)'),
      ('Bromfenac Sodium', 'Painkillers (NSAIDs)'),
      ('Ibuprofen Tablets', 'Painkillers (NSAIDs)'),
      ('Amoxycillin', 'Penicillin'),
    ]) {
      final names = genericNames.where((n) => n.contains(part));
      expect(names, isNotEmpty, reason: part);
      for (final n in names) {
        expect(groupInName(n), group, reason: n);
        final p = Patient(
            id: 'p', name: 'T', phone: '', sex: 'Male', age: 40, ageOn: DateTime(2026), allergies: [group]);
        expect(allergyClash(Medicine(id: 'm', salt: n), p), group, reason: n);
      }
    }
    // A sulphate is not a sulfa drug.
    for (final n in genericNames.where((n) => RegExp('sulphate|picosulph', caseSensitive: false).hasMatch(n))) {
      if (!n.contains('Sulphacetamide')) expect(groupInName(n), isNot('Sulfa drugs'), reason: n);
    }
    expect(groupInName('Meropenem Injection IP 1 g'), isNull, reason: 'the doctor must decide');
  });

  for (final width in const [1280.0, 390.0]) {
    testWidgets('a name from the list gets its dose and goes on the visit, at ${width.toInt()} wide', (t) async {
      t.view
        ..physicalSize = Size(width, 900)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final app = AppState(MemoryStore());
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

      Future<void> search(String text) async {
        final f = find.descendant(
            of: find.byWidgetPredicate((w) => w is Field && w.label == 'Find a medicine by salt or brand'),
            matching: find.byType(TextField));
        await t.ensureVisible(f);
        await t.enterText(f, text);
        await t.pumpAndSettle();
      }

      await tap('Rahul Verma (sample)');
      await tap('Start visit');
      final v = app.openVisit('sample-3')!;
      await search('tablet');
      expect(find.textContaining('more. Type more of the name'), findsOneWidget);

      await search('azithromycin 250');
      expect(find.text('Not in your list yet'), findsOneWidget);
      await tap('Azithromycin Tablets IP 250 mg');
      expect(v.rx, isEmpty, reason: 'nothing is added before the doctor saves');
      await tap('1-0-0');
      await tap('Save medicine');
      expect(v.rx.single.medicine.salt, 'Azithromycin Tablets IP 250 mg');
      expect(doseText(v.rx.single).en, '1 tablet in the morning, for 3 days');
      expect(checkSummary(v.rx.single.medicine, app.patients['sample-3']!).text, contains('No clash with the recorded allergy'));

      await search('amoxycillin clavulan');
      final penicillin = app.findGenerics('amoxycillin clavulan').first;
      await tap(penicillin);
      await tap('Save medicine');
      expect(v.rx, hasLength(1));
      expect(find.textContaining('It clashes with the allergy to Penicillin'), findsOneWidget);
      await app.flush(v);
      await t.pumpAndSettle();
    });
  }
}
