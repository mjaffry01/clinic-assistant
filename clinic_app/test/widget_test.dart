import 'package:clinic_app/app_state.dart';
import 'package:clinic_app/lock.dart';
import 'package:clinic_app/main.dart';
import 'package:clinic_app/models.dart';
import 'package:clinic_app/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final size in const [Size(1280, 900), Size(390, 844)]) {
    testWidgets('a visit from the list to finished, at ${size.width.toInt()} wide', (t) async {
      t.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final app = AppState(MemoryStore());
      await app.load();
      await app.addSamples();
      await app.saveProfile(DoctorProfile(name: 'Dr Test', qualifications: 'MBBS', registration: 'TEST-1'));
      await t.pumpWidget(ClinicApp(state: app, lock: AppLock(MemoryStore())));

      Future<void> tap(String text) async {
        final f = find.text(text).first;
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await tap('Rahul Verma (sample)');
      await tap('Start visit');
      await tap('Fever');
      await tap('Viral fever (B34.9)');
      await tap('Throat infection');
      expect(find.textContaining('Amoxicillin 500 mg was not added'), findsOneWidget);
      await tap('Preview prescription');
      expect(find.textContaining('PARACETAMOL 650 MG'), findsOneWidget);
      expect(find.textContaining('AMOXICILLIN'), findsNothing);
      await tap('Finish visit');
      expect(find.text('Done'), findsOneWidget);
      expect(app.history('sample-3'), hasLength(3));

      await tap('Rahul Verma (sample)');
      await tap('Open prescription');
      await tap('Correct this visit');
      expect(find.text('Complaints'), findsOneWidget);
      expect(app.openVisit('sample-3')!.diagnosis, 'Viral fever (B34.9)');
      await t.pump(const Duration(seconds: 1));
    });
  }

  testWidgets('a child gets no templates and no ready dose', (t) async {
    t.view
      ..physicalSize = const Size(1280, 900)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final app = AppState(MemoryStore());
    await app.load();
    await app.addSamples();
    await t.pumpWidget(ClinicApp(state: app, lock: AppLock(MemoryStore())));
    await t.tap(find.text('Arjun Das (sample)'));
    await t.pumpAndSettle();
    await t.tap(find.text('Start visit'));
    await t.pumpAndSettle();
    expect(find.textContaining('under 18'), findsOneWidget);
    expect(find.text('Add from your templates'), findsNothing);
  });
}
