import 'package:clinic_app/app_state.dart';
import 'package:clinic_app/lock.dart';
import 'package:clinic_app/main.dart';
import 'package:clinic_app/models.dart';
import 'package:clinic_app/seed.dart';
import 'package:clinic_app/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('finding: other words work, best matches come first, no duplicates in the lists', () {
    final app = AppState(MemoryStore());
    expect(app.findComplaints('diarrhoea'), ['Loose motions']);
    expect(app.findComplaints('CHEST').first, 'Chest pain');
    expect(app.findComplaints('  '), isEmpty);
    expect(app.tidyComplaint('  chest   PAIN '), 'Chest pain');
    expect(app.tidyComplaint('snake  bite'), 'Snake bite');
    final all = [...complaintList, ...moreComplaints].map((x) => x.toLowerCase());
    expect(all.toSet(), hasLength(all.length));
    expect(complaintWords.keys.toSet().difference({...complaintList, ...moreComplaints}), isEmpty);
  });

  test('durations are saved, shown, and go away with the complaint; old visits still open', () {
    final v = Visit(id: 'v', patientId: 'p', date: DateTime(2026))
      ..toggleComplaint('Fever')
      ..toggleComplaint('Cough')
      ..setComplaintTime('Fever', '3 days');
    final back = Visit.fromJson(v.toJson());
    expect(back.complaintText, 'Fever (3 days), Cough');
    back.toggleComplaint('Fever');
    back.toggleComplaint('Fever');
    expect(back.complaintText, 'Cough, Fever');
    expect(Visit.fromJson(v.toJson()..remove('complaintTimes')).complaintText, 'Fever, Cough');
  });

  for (final width in const [1280.0, 390.0]) {
    testWidgets('choose buttons in Settings, then add complaints to a visit, at ${width.toInt()} wide', (t) async {
      t.view
        ..physicalSize = Size(width, 900)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final store = MemoryStore(), app = AppState(store);
      await app.load();
      await app.addSamples();
      await t.pumpWidget(ClinicApp(state: app, lock: AppLock(MemoryStore())));

      Future<void> tapOn(Finder f) async {
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      Future<void> type(String label, String text) async {
        final f = find.descendant(
            of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
            matching: find.byType(TextField));
        await t.ensureVisible(f.first);
        await t.enterText(f.first, text);
        await t.pumpAndSettle();
      }

      await tapOn(find.text('Settings'));
      await tapOn(find.byTooltip('Remove Leg swelling'));
      await type('Add a button', 'dizz');
      await tapOn(find.text('Dizziness'));
      final reopened = AppState(store);
      await reopened.load();
      expect(reopened.complaintButtons, [...complaintList.where((x) => x != 'Leg swelling'), 'Dizziness']);

      await tapOn(find.text('← Today'));
      await tapOn(find.text('Rahul Verma (sample)').first);
      await tapOn(find.text('Start visit'));
      expect(find.text('Leg swelling'), findsNothing);
      await tapOn(find.text('Fever').first);
      await tapOn(find.text('3 days').first);
      await type('Find or type another complaint', 'snake bite');
      await tapOn(find.text('Add "Snake bite"'));
      await type('Or type it', '2 weeks');
      expect(find.widgetWithText(TextField, '2 weeks'), findsOneWidget, reason: 'the box keeps what is typed');
      await type('Or type it', '2 weeks, on and off');
      await type('Find or type another complaint', 'fever');
      expect(find.text('Fever is already on this visit.'), findsOneWidget);

      final v = app.openVisit('sample-3')!;
      expect(v.complaintText, 'Fever (2 weeks, on and off), Snake bite');
      await app.flush(v);
      expect(Visit.fromJson((await store.all('visit'))[v.id]!).complaintText, 'Fever (2 weeks, on and off), Snake bite');
      await t.pumpAndSettle();
    });
  }
}
