import 'dart:convert';
import 'dart:io';

import 'package:clinic_app/app_state.dart';
import 'package:clinic_app/assistant.dart';
import 'package:clinic_app/lock.dart';
import 'package:clinic_app/models.dart';
import 'package:clinic_app/rules.dart';
import 'package:clinic_app/screens/preview.dart';
import 'package:clinic_app/screens/register.dart';
import 'package:clinic_app/screens/visit.dart';
import 'package:clinic_app/seed.dart';
import 'package:clinic_app/store.dart';
import 'package:clinic_app/ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _Drafts implements Assistant {
  Map<String, dynamic>? sent;
  @override
  bool get practice => false;
  @override
  Future<Map<String, dynamic>> ask(AssistantTask task, Map<String, dynamic> input) async {
    sent = input;
    if (task == AssistantTask.ask) {
      return {'answer': 'Yes, it is.', 'changes': [{'field': 'In English', 'text': 'New dose'}, {'field': 'Other', 'text': 'x'}]};
    }
    return {
      'summary': 'Burning urine for 3 days, no fever.', 'suspected': 'Kidney stone',
      'provedBy': 'Urine culture: E. coli', 'reasons': [{'salt': 'Paracetamol 650 mg', 'for': 'Pain on passing urine'}],
      'followDays': 5, 'checks': ['Burning gone', 'Urine routine'], 'gaps': ['Nothing recorded supports vitamin C.'],
    };
  }
}

void main() {
  final doctor = DoctorProfile(name: 'A', qualifications: 'MBBS', registration: '1');
  Future<(AppState, Visit, _Drafts)> start() async {
    final a = _Drafts(), app = AppState(MemoryStore(), assistant: a);
    await app.load();
    await app.addSamples();
    await app.saveProfile(doctor);
    return (app, app.startVisit('sample-2'), a);
  }

  Future<void> show(WidgetTester t, AppState app, Widget page, {double width = 1400}) async {
    t.view
      ..physicalSize = Size(width, 30000)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(LockScope(
        lock: AppLock(MemoryStore()), child: AppScope(state: app, child: MaterialApp(theme: appTheme(), home: page))));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  }

  test('a suspicion alone can be printed, and proof must be named and still fit the diagnosis', () {
    final p = Patient(id: 'p', name: 'T', phone: '9800000000', age: 40, ageOn: DateTime(2026), sex: 'Male', allergyStatus: noneKnown);
    final v = Visit(id: 'v', patientId: 'p', date: DateTime(2026, 12, 19));
    expect(prescriptionBlocks(v, p, doctor).single, startsWith('Enter the diagnosis'));
    v.suspected = 'Typhoid';
    expect(prescriptionBlocks(v, p, doctor), isEmpty);
    v
      ..diagnosis = 'Typhoid'
      ..provedFor = 'Typhoid';
    expect(prescriptionBlocks(v, p, doctor).single, contains('which report'));
    v.proof = 'Blood culture: Salmonella Typhi';
    expect((prescriptionBlocks(v, p, doctor).length, v.proved), (0, true));
    final again = Visit.fromJson(v.toJson());
    expect((again.proved, again.proof, again.suspected), (true, v.proof, 'Typhoid'));
    v.diagnosis = 'Malaria';
    expect(v.proved, isFalse);
  });

  testWidgets('a draft is used only part by part, and proof needs a report', (t) async {
    final (app, v, a) = await start();
    v
      ..diagnosis = 'Urinary tract infection (N39.0)'
      ..answers['Any fever?'] = 'No'
      ..rx.add(startItem(app.medicines.values.firstWhere((m) => m.salt == 'Paracetamol 650 mg')));
    await show(t, app, VisitScreen(v.id));
    Future<void> tap(Finder f) async {
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap(find.text('Draft from this visit'));
    expect(a.sent!.containsKey('appLists'), isFalse);
    expect(a.sent.toString(), isNot(contains('Imran')));
    expect((v.summary, v.suspected, v.followDays, v.rx.single.reason), ('', '', 0, ''));
    expect(find.text('Diagnosis confirmed by'), findsNothing, reason: 'no report is on record');
    expect(find.textContaining('Not supported, or missing: Nothing recorded'), findsOneWidget);
    for (final x in ['Clinical summary', 'Suspected', 'Paracetamol 650 mg is for', 'Next visit']) {
      await tap(find.bySemanticsLabel('Use $x'));
    }
    expect((v.summary, v.suspected, v.followDays), ('Burning urine for 3 days, no fever.', 'Kidney stone', 5));
    expect((v.rx.single.reason, v.checkText), ('Pain on passing urine', 'Burning gone; Urine routine'));
    await tap(find.bySemanticsLabel('Remove Next visit'));
    expect((v.followDays, v.checkText), (0, ''));
    app.edit(v, (v) => v.results['Urine culture'] = 'E. coli');
    await t.pumpAndSettle();
    await tap(find.bySemanticsLabel('Use Diagnosis confirmed by'));
    expect((v.proved, v.proof), (true, 'Urine culture: E. coli'));
    await t.pump(const Duration(seconds: 1));
    await show(t, app, VisitScreen(v.id, key: const ValueKey('phone')), width: 390);
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('the paper shows the whole case, and nothing private', (t) async {
    final (app, v, _) = await start();
    v
      ..note = 'PRIVATE NOTE'
      ..vitals.addAll({'Height cm': '165', 'Weight kg': '64', 'Waist cm': '94'})
      ..toggleComplaint('Burning urine')
      ..exam.add('Abdomen soft')
      ..tests.addAll(['Urine culture', 'Creatinine'])
      ..results['Urine culture'] = 'E. coli'
      ..summary = 'Three days of burning.'
      ..suspected = 'Kidney stone'
      ..diagnosis = 'Urinary tract infection (N39.0)'
      ..followDays = 10
      ..followChecks.add('Urine routine')
      ..rx.add(startItem(app.medicines.values.firstWhere((m) => m.salt == 'Paracetamol 650 mg'))..reason = 'Pain');
    app.patients['sample-2']!
      ..language = 'Hindi'
      ..illnesses = ['Diabetes'];
    await show(t, app, PreviewScreen(v.id));
    String paper() => t.widgetList<RichText>(find.byType(RichText)).map((x) => x.text.toPlainText()).join('\n');
    for (final x in [
      'Name:\u00A0Imran Sheikh (sample)', 'Age:\u00A041 years', 'Sex:\u00A0Male', 'Height:\u00A0165\u00A0cm', 'Weight:\u00A064\u00A0kg', 'BMI:\u00A023.5', 'Waist:\u00A094\u00A0cm', 'Tests advised: Creatinine', 'Complaints: Burning urine', 'History: Diabetes',
      'Examination: Abdomen soft', 'Reports: Urine culture: E. coli', 'Clinical summary: Three days of burning.',
      'Suspected, not proved yet: Kidney stone', 'Clinical diagnosis: Urinary tract infection', 'For: Pain',
      'Next visit: after 10 days, about', '10 दिन बाद', 'To check at the next visit: Urine routine',
    ]) {
      expect(paper(), contains(x));
    }
    expect(paper(), allOf(isNot(contains('PRIVATE')), isNot(contains('Overweight')), isNot(contains('Waist cm'))));
    v
      ..proof = 'Urine culture: E. coli'
      ..provedFor = v.diagnosis;
    await show(t, app, PreviewScreen(v.id, key: const ValueKey('b')));
    expect(paper(), allOf(contains('Confirmed diagnosis: Urinary'), contains('Proved by: Urine culture: E. coli'), isNot(contains('Clinical diagnosis'))));
  });

  testWidgets('the date of birth is asked for, checked and counted as the age', (t) async {
    expect([for (final x in ['31022000', '1508198', '15081984', '01013000', '01011800']) readDob(x) != null],
        [false, false, true, false, false]);
    final app = AppState(MemoryStore());
    await app.load();
    await show(t, app, const RegisterScreen());
    Future<void> type(String label, String x) async {
      await t.enterText(find.descendant(of: find.widgetWithText(Field, label), matching: find.byType(TextField)), x);
      await t.pump();
    }

    Future<void> tap(String x) async {
      await t.tap(find.text(x).first);
      await t.pumpAndSettle();
    }

    await type('Mobile number', '9800000000');
    await type('Full name', 'Test');
    for (final x in ['Male', 'None known']) {
      await tap(x);
    }
    await t.tap(find.byType(CheckboxListTile));
    await tap("Register and add to today's list");
    expect(find.textContaining('date of birth as 8 digits'), findsOneWidget);
    expect(app.patients, isEmpty);
    await type('Date of birth, DDMMYYYY', '15081984');
    await tap("Register and add to today's list");
    final p = app.patients.values.single;
    expect((p.dobDigits, p.ageAt(DateTime(2026, 8, 14)), p.ageAt(DateTime(2026, 8, 15))), ('15081984', 41, 42));
    expect(Patient.fromJson(p.toJson()).dobDigits, '15081984');
    await t.pump(const Duration(seconds: 1));
  });

  Future<(AppState, Visit, _Drafts)> ready() async {
    final (app, v, a) = await start();
    v
      ..diagnosis = 'Fever'
      ..summary = 'Fever for 3 days.'
      ..rx.add(startItem(app.medicines.values.firstWhere((m) => m.salt == 'Paracetamol 650 mg'))
        ..dose = '1-0-1'
        ..days = 3);
    app.patients['sample-2']!.setDob(DateTime(1985, 3, 7));
    return (app, v, a);
  }

  testWidgets('WhatsApp gets a locked PDF and a message that does not give the date away', (t) async {
    final (app, v, _) = await ready();
    (Uint8List, String, String)? sent;
    await show(t, app, PreviewScreen(v.id, send: (pdf, file, phone, message) async {
      sent = (pdf, phone, message);
      return 'Paste it now.';
    }));
    await t.runAsync(() async {
      await t.tap(find.text('Send on WhatsApp'));
      for (var i = 0; i < 60 && sent == null; i++) {
        await t.pump();
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    });
    await t.pumpAndSettle();
    final (pdf, phone, message) = sent!;
    expect(latin1.decode(pdf), contains('/AESV2'));
    expect(phone, app.patients['sample-2']!.phone);
    expect(message, allOf(contains('DDMMYYYY'), isNot(contains('1985')), isNot(contains('Fever'))));
    expect(find.text('Paste it now.'), findsOneWidget);
    if (Platform.environment['OUTPDF'] case final out?) File(out).writeAsBytesSync(pdf);

    expect(v.copies, hasLength(1));
    await app.keepCopy(v);
    expect(v.copies, hasLength(1), reason: 'nothing changed');
    v.summary = 'Fever for 4 days.';
    app.profile = DoctorProfile(name: 'New name', qualifications: 'MBBS', registration: '1');
    await app.keepCopy(v);
    expect(Visit.fromJson(jsonDecode(jsonEncode(v.toJson()))).copies, hasLength(2));
    await show(t, app, PreviewScreen(v.id, key: const ValueKey('old'), copy: 0));
    expect(find.textContaining('Fever for 3 days.', findRichText: true), findsOneWidget);
    expect(find.text('New name'), findsNothing);
    expect(find.text('Finish visit'), findsNothing);
  });

  testWidgets('without a date of birth it prints but does not send, until the date is saved', (t) async {
    final (app, v, _) = await ready();
    final p = app.patients['sample-2']!..dob = null;
    await show(t, app, PreviewScreen(v.id));
    bool on(String x) => t.widget<ButtonStyleButton>(find.ancestor(of: find.text(x), matching: find.bySubtype<ButtonStyleButton>())).enabled;
    expect((on('Print'), on('Share PDF'), on('Send on WhatsApp')), (true, false, false));
    await t.enterText(find.byType(TextField), '07031985');
    await t.pump();
    await t.tap(find.text('Save date of birth'));
    await t.pumpAndSettle();
    expect((p.dobDigits, on('Send on WhatsApp')), ('07031985', true));
  });

  testWidgets('a right-click changes a line or asks Claude, and nothing changes by itself', (t) async {
    final (app, v, a) = await ready();
    app.patients['sample-2']!.language = 'Hindi';
    await show(t, app, PreviewScreen(v.id));
    Future<void> open(String x) async {
      await t.tap(find.textContaining(x, findRichText: true).first, buttons: kSecondaryButton);
      await t.pumpAndSettle();
    }

    await open('PARACETAMOL');
    await t.enterText(find.descendant(of: find.widgetWithText(Field, 'In doubt? Ask Claude about this'), matching: find.byType(TextField)), 'Is this enough for Imran?');
    await t.pump();
    await t.tap(find.text('Ask Claude'));
    await t.pumpAndSettle();
    expect((a.sent!['part'], a.sent!['question']), ('Paracetamol 650 mg', 'Is this enough for [removed]?'));
    expect(find.text('Yes, it is.'), findsOneWidget);
    expect(v.rx.single.own, isFalse);
    await t.tap(find.text('Use this text').first);
    await t.pumpAndSettle();
    expect(find.textContaining('The Hindi line still says'), findsOneWidget);
    expect(v.rx.single.own, isFalse);
    final hindi = doseText(v.rx.single).hi;
    await t.tap(find.text('Save change'));
    await t.pumpAndSettle();
    expect(doseText(v.rx.single), (en: 'New dose', hi: hindi));
    await open('Fever for 3 days');
    await t.enterText(find.descendant(of: find.widgetWithText(Field, 'Clinical summary'), matching: find.byType(TextField)), 'By hand');
    await t.tap(find.text('Save change'));
    await t.pumpAndSettle();
    expect(v.summary, 'By hand');
    v.status = VisitStatus.done;
    await show(t, app, PreviewScreen(v.id, key: const ValueKey('done')));
    await open('By hand');
    expect(find.text('Save change'), findsNothing);
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('the doctor can prescribe against an allergy, but only with a reason', (t) async {
    final (app, v, _) = await ready();
    final p = app.patients['sample-2']!
      ..allergyStatus = allergyRecorded
      ..allergyList = [Allergy(group: 'Penicillin')];
    await show(t, app, VisitScreen(v.id));
    Future<void> tap(Finder f) async {
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await t.enterText(find.descendant(of: find.widgetWithText(Field, 'Find a medicine by salt or brand'), matching: find.byType(TextField)), 'amoxicillin 500');
    await t.pumpAndSettle();
    await tap(find.text('Amoxicillin 500 mg').first);
    expect(v.rx, hasLength(1));
    await tap(find.text('Prescribe Amoxicillin 500 mg anyway'));
    await tap(find.text('Prescribe anyway'));
    expect(v.rx, hasLength(1), reason: 'no reason yet');
    await t.enterText(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)), 'Tested, not allergic');
    await t.pump();
    await tap(find.text('Prescribe anyway'));
    final r = v.rx.last
      ..dose = '1-1-1'
      ..days = 5;
    expect((r.medicine.salt, prescriptionBlocks(v, p, doctor).length), ('Amoxicillin 500 mg', 0));
    await show(t, app, PreviewScreen(v.id));
    expect(find.textContaining("Doctor's decision, knowing about: allergy to Penicillin. Tested, not allergic", findRichText: true), findsOneWidget);
    p.allergyList.add(Allergy(substance: 'Amoxicillin'));
    expect(stopFor(r.medicine, p, v.date) == r.overrideFor || prescriptionBlocks(v, p, doctor).isNotEmpty, isTrue);
    expect((r.fresh().overrideWhy, r.fresh().overrideFor, r.overrideWhy), ('', '', 'Tested, not allergic'));
    v.rx.remove(r);
    await t.pump(const Duration(seconds: 1));
  });
}
