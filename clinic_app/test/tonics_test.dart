import 'package:clinic_app/app_state.dart';
import 'package:clinic_app/lock.dart';
import 'package:clinic_app/main.dart';
import 'package:clinic_app/models.dart';
import 'package:clinic_app/rules.dart';
import 'package:clinic_app/seed.dart';
import 'package:clinic_app/store.dart';
import 'package:clinic_app/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every starting vitamin and tonic has a full instruction in English and Hindi', () {
    for (final m in draftTonics()) {
      final t = doseText(startItem(m));
      expect(t.en, isNotEmpty, reason: m.salt);
      expect(t.hi, isNotEmpty, reason: m.salt);
      expect(m.allergyGroup, '', reason: m.salt);
    }
    final all = draftMedicines();
    expect(all.map((m) => m.id).toSet().length, all.length);
    expect(all.map((m) => m.salt.toLowerCase()).toSet().length, all.length);
  });

  test('an older list gets the tonics once, and the doctor\'s own changes stay', () async {
    final store = MemoryStore();
    await store.put('setup', 'seeded', {'version': 1});
    final own = Medicine(id: 'x', salt: 'zinc 20 MG', brands: ['Mine'], doses: ['0-0-1']);
    await store.put('medicine', 'x', own.toJson());
    final a = AppState(store);
    await a.load();
    expect(a.medicines.length, draftTonics().length, reason: 'the doctor\'s zinc replaces the starting one');
    expect(a.medicines['x']!.brands, ['Mine']);
    expect(a.medicines.containsKey('para'), isFalse, reason: 'a deleted medicine does not come back');
    await a.removeMedicine('vitc');
    final b = AppState(store);
    await b.load();
    expect(b.medicines.containsKey('vitc'), isFalse);
  });

  for (final width in const [1280.0, 390.0]) {
    testWidgets('a new tonic can be added inside the visit, at ${width.toInt()} wide', (t) async {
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

      Future<void> fill(String label, String text) async {
        final f = find.descendant(
            of: find.byWidgetPredicate((w) => w is Field && w.label == label), matching: find.byType(TextField));
        await t.ensureVisible(f);
        await t.enterText(f, text);
        await t.pumpAndSettle();
      }

      await tap('Rahul Verma (sample)');
      await tap('Start visit');
      final v = app.openVisit('sample-3')!;

      await fill('Find a medicine by salt or brand', 'Hepto Plus');
      expect(find.textContaining('No match in your medicine list'), findsOneWidget);
      await tap('Add "Hepto Plus" as a new medicine');
      expect(find.widgetWithText(TextField, 'Hepto Plus'), findsOneWidget, reason: 'what was typed is kept');
      await tap('← Back to the visit');
      expect(v.rx, isEmpty, reason: 'going back adds nothing');

      await tap('Add "Hepto Plus" as a new medicine');
      await tap('None of these');
      await tap('Syrup, cream or other');
      await fill('Usual instruction, or leave empty to write it each time', '2 teaspoons at night');
      await tap('Save medicine');
      expect(v.rx.single.medicine.salt, 'Hepto Plus');
      expect(doseText(v.rx.single).en, '2 teaspoons at night');
      expect(app.findMedicines('hepto'), hasLength(1), reason: 'it is in the list for next time');

      await tap('Add a new medicine');
      await fill('Salt and strength', 'Ampicillin 500 mg');
      await tap('Save medicine');
      expect(v.rx, hasLength(1), reason: 'the allergy check still applies');
      expect(find.textContaining('It clashes with the allergy to Penicillin'), findsOneWidget);
      await fill('Find a medicine by salt or brand', 'b-complex');
      await tap('B-complex with vitamin C');
      expect(find.text('Added: B-complex with vitamin C.'), findsOneWidget);
      await t.ensureVisible(find.text('Remove').last);
      await t.tap(find.text('Remove').last);
      await t.pumpAndSettle();
      expect(v.rx, hasLength(1));
      expect(find.text('Added: B-complex with vitamin C.'), findsNothing);
      await app.flush(v);
      await t.pumpAndSettle();
    });
  }
}
