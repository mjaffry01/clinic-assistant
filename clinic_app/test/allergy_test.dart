import 'dart:convert';

import 'package:clinic_app/app_state.dart';
import 'package:clinic_app/assistant.dart';
import 'package:clinic_app/lock.dart';
import 'package:clinic_app/main.dart';
import 'package:clinic_app/models.dart';
import 'package:clinic_app/practice_assistant.dart';
import 'package:clinic_app/rules.dart';
import 'package:clinic_app/store.dart';
import 'package:clinic_app/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final day = DateTime(2026, 12, 19);
  Patient person(List<Allergy> list, [String status = allergyRecorded]) => Patient(
      id: 'p', name: 'Om Rao', phone: '9812345678', age: 40, ageOn: day, sex: 'Male', allergyStatus: status, allergyList: list);
  Medicine med(String salt, [String? group]) => Medicine(id: 'm', salt: salt, allergyGroup: group);

  test('records saved by the old app still protect the patient', () {
    final old = person([]).toJson()
      ..remove('allergyStatus')
      ..remove('allergyList')
      ..['allergies'] = ['Penicillin', otherAllergyLabel]
      ..['otherAllergy'] = 'ibuprofen';
    final p = Patient.fromJson(jsonDecode(jsonEncode(old)));
    expect(p.hasAllergy, isTrue);
    expect(allergyClash(med('Amoxicillin 500 mg'), p), contains('Penicillin'));
    expect(allergyClash(med('Ibuprofen 400 mg'), p), isNotNull);
    expect(allergyClash(med('Paracetamol 500 mg'), p), isNull);
    final again = Patient.fromJson(jsonDecode(jsonEncode(p.toJson())));
    expect(again.allergyLine, p.allergyLine);
    final none = Patient.fromJson(jsonDecode(jsonEncode(old..['allergies'] = [noneKnown])));
    expect((none.hasAllergy, none.allergyStatus), (false, noneKnown));
  });

  test('the new groups stop their medicines', () {
    for (final (group, salt) in const [
      ('Cephalosporins', 'Cefixime 200 mg'), ('Macrolides', 'Azithromycin 500 mg'), ('Fluoroquinolones', 'Ciprofloxacin 500 mg'),
      ('Tetracyclines', 'Doxycycline 100 mg'), ('Opioids', 'Tramadol 50 mg'), ('Local anaesthetics', 'Lignocaine 2% injection'),
      ('Antiseizure (phenytoin type)', 'Carbamazepine 200 mg'), ('Iron injection', 'Iron sucrose injection'),
    ]) {
      expect(allergyClash(med(salt), person([Allergy(group: group)])), contains(group), reason: salt);
      expect(allergyClash(med('Paracetamol 500 mg'), person([Allergy(group: group)])), isNull);
    }
  });

  test('only this medicine, side effects, foods and ruled-out allergies', () {
    final one = person([Allergy(substance: 'Amoxicillin', wholeGroup: false)]);
    expect(allergyClash(med('Amoxicillin 500 mg'), one), isNotNull);
    expect(allergyClash(med('Ampicillin 250 mg'), one), isNull);

    final upset = person([Allergy(substance: 'Ibuprofen', reaction: sideEffectOnly)]);
    expect(allergyClash(med('Ibuprofen 400 mg'), upset), isNull);
    expect(checkSummary(med('Ibuprofen 400 mg'), upset), isA<({String text, bool warn})>().having((x) => x.warn, 'warns', isTrue));

    final food = person([Allergy(kind: 'Food', substance: 'Soya')]);
    expect(allergyClash(med('Soya protein powder'), food), isNull);
    expect(allergyCautions(med('Soya protein powder'), food).single, contains('food allergy'));

    final cleared = person([Allergy(group: 'Penicillin', certainty: allergyRuledOut)]);
    expect((cleared.hasAllergy, allergyClash(med('Amoxicillin 500 mg'), cleared)), (false, null));

    expect(allergyClash(med('Mefenamic acid 250 mg'), person([Allergy(substance: 'Folic acid')])), isNull);
  });

  test('the alert says what happened and how sure it is, and related groups warn', () {
    final p = person([Allergy(group: 'Penicillin', reaction: 'Anaphylaxis', certainty: saidByPatient)]);
    expect(allergyClash(med('Amoxicillin 500 mg'), p), allOf(contains('Anaphylaxis'), contains(saidByPatient)));
    expect(allergyClash(med('Cefixime 200 mg'), p), isNull);
    expect(checkSummary(med('Cefixime 200 mg'), p).text, contains('cross-react'));
    expect(checkSummary(med('Meropenem 1 g injection'), p).warn, isTrue);
    expect(checkSummary(med('Paracetamol 500 mg'), person([], allergyUnsure)).text, contains('could not be confirmed'));
    expect(allergyQuestion(Allergy(substance: 'sulfa')), contains('which sulfa'));
    expect(allergyQuestion(Allergy(kind: 'Food', substance: 'Shellfish')), contains('not a reason'));
  });

  test('the assistant gets the allergy in full, but no names', () {
    final p = person([
      Allergy(group: 'Penicillin', reaction: 'Anaphylaxis', certainty: allergyConfirmed, checkedBy: 'Dr Sunita Mehta',
          details: 'Om was admitted'),
    ])..illnesses = ['Asthma'];
    final v = Visit(id: 'v', patientId: 'p', date: day, diagnosis: 'Sinusitis')..toggleComplaint('Fever');
    v.rx.add(RxItem(medicine: med('Paracetamol 650 mg'), own: true, ownEn: 'twice a day'));
    final sent = jsonEncode(prescriptionInput(v, p, []));
    for (final x in ['Penicillin', 'Anaphylaxis', 'Asthma', 'Sinusitis', 'Fever', 'Paracetamol 650 mg: twice a day']) {
      expect(sent, contains(x));
    }
    for (final x in ['Mehta', 'Sunita', 'Rao', '98123']) {
      expect(sent, isNot(contains(x)));
    }
    expect(RegExp(r'\bOm\b').hasMatch(sent), isFalse);
  });

  for (final width in const [1280.0, 390.0]) {
    Future<(AppState, Future<void> Function(Finder))> open(WidgetTester t) async {
      t.view
        ..physicalSize = Size(width, 900)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final app = AppState(MemoryStore(), assistant: const PracticeAssistant());
      await app.load();
      await app.addSamples();
      await t.pumpWidget(ClinicApp(state: app, lock: AppLock(MemoryStore())));
      return (
        app,
        (Finder f) async {
          await t.ensureVisible(f.first);
          await t.pumpAndSettle();
          await t.tap(f.first);
          await t.pumpAndSettle();
        }
      );
    }

    testWidgets('an allergy is recorded with its details, at ${width.toInt()} wide', (t) async {
      final (app, tap) = await open(t);
      await tap(find.text('Rahul Verma (sample)'));
      await tap(find.text('Edit details'));
      await tap(find.text('Add another medicine, food or other allergy'));
      await tap(find.text('Save allergy'));
      expect(find.text('Write what caused it.'), findsOneWidget);
      final box = find.descendant(
          of: find.byWidgetPredicate((w) => w is Field && w.label.startsWith('Exact medicine')), matching: find.byType(TextField));
      await t.ensureVisible(box);
      await t.enterText(box, 'Azithromycin');
      await t.pumpAndSettle();
      await tap(find.text('Only this medicine'));
      await tap(find.text(reactionTypes.first));
      await tap(find.text(saidByPatient));
      await tap(find.text('Save allergy'));
      expect(find.text('Azithromycin'), findsWidgets);
      await tap(find.text('Save changes'));
      final p = app.patients['sample-3']!;
      expect(p.allergyList, hasLength(2), reason: 'penicillin is kept');
      expect(allergyClash(med('Azithromycin 250 mg'), p), contains(reactionTypes.first));
      expect(allergyClash(med('Clarithromycin 250 mg'), p), isNull);
      expect(find.text('Avoid: only this medicine'), findsOneWidget, reason: 'the summary shows the details');
    });

    testWidgets('suggested medicines obey the allergy and are added one by one, at ${width.toInt()} wide', (t) async {
      final (app, tap) = await open(t);
      await tap(find.text('Rahul Verma (sample)'));
      await tap(find.text('Start visit'));
      final v = app.openVisit('sample-3')!;
      final button = find.widgetWithText(FilledButton, 'Suggest medicines');
      expect(t.widget<FilledButton>(button).onPressed, isNull, reason: 'nothing to go on yet');
      await tap(find.text('Sore throat'));
      await tap(find.text('Suggest medicines'));
      expect(find.textContaining('You have not set a diagnosis'), findsOneWidget);
      expect(find.textContaining('Blocked: allergy to Penicillin'), findsOneWidget);
      expect(v.rx, isEmpty);
      await tap(find.bySemanticsLabel(RegExp('Add.* Paracetamol 650 mg')));
      expect(v.rx.single.medicine.salt, 'Paracetamol 650 mg');
      expect(find.textContaining('The visit has changed'), findsNothing, reason: 'adding one does not date the rest');
      await app.flush(v);
      await t.pumpAndSettle();
    });
  }
}
