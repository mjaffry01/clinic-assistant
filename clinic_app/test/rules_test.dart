import 'package:clinic_app/app_state.dart';
import 'package:clinic_app/models.dart';
import 'package:clinic_app/rules.dart';
import 'package:clinic_app/seed.dart';
import 'package:clinic_app/store.dart';
import 'package:flutter_test/flutter_test.dart';

Patient patient({List<String> allergies = const [noneKnown], String other = '', int age = 34}) => Patient(
    id: 'p', name: 'Test', phone: '9800000000', age: age, ageOn: DateTime.now(), sex: 'Male',
    allergies: allergies, otherAllergy: other);

final meds = {for (final m in draftMedicines()) m.id: m};

class FailingStore extends MemoryStore {
  bool fail = false;
  @override
  Future<void> put(String collection, String id, Map<String, dynamic> record) async {
    if (fail) throw StateError('disk full');
    return super.put(collection, id, record);
  }
}

void main() {
  group('allergy', () {
    test('blocks by group, by name when the group is unset, and by free text', () {
      final p = patient(allergies: ['Penicillin']);
      expect(allergyClash(meds['amox']!, p), 'Penicillin');
      expect(allergyClash(meds['para']!, p), isNull);
      expect(allergyClash(Medicine(id: 'x', salt: 'Ampicillin 250 mg'), p), 'Penicillin');
      expect(allergyClash(Medicine(id: 'x', salt: 'Ibuprofen 400 mg'), patient(allergies: ['Painkillers (NSAIDs)'])),
          isNotNull);
      final o = patient(allergies: [otherAllergyLabel], other: 'azithromycin');
      expect(allergyClash(meds['azi']!, o), 'azithromycin');
      expect(allergyClash(meds['para']!, o), isNull);
    });
    test('says when it could not check', () {
      final x = Medicine(id: 'x', salt: 'Something 5 mg');
      expect(checkSummary(x, patient(allergies: ['Penicillin'])).warn, isTrue);
      expect(checkSummary(meds['para']!, patient(allergies: [otherAllergyLabel], other: 'x')).warn, isTrue);
      expect(checkSummary(meds['para']!, patient(allergies: ['Penicillin'])).warn, isFalse);
    });
    test('templates and repeats skip a clashing medicine', () async {
      final app = AppState(MemoryStore());
      await app.load();
      await app.savePatient(patient(allergies: ['Penicillin']));
      final v = app.startVisit('p');
      final r = app.applyTemplate(v, app.templates['t03']!);
      expect(r.blocked, hasLength(1));
      expect(v.rx.map((x) => x.medicine.id), ['para']);
      app.applyTemplate(v, app.templates['t03']!);
      expect(v.rx, hasLength(1), reason: 'no duplicates');
      expect(app.templates['t03']!.diets, ['Throat pain']);
      await app.flush(v);
      app.dispose();
    });
  });

  test('vitals catch typing mistakes', () {
    String? a(String l, String x) => vitalProblem(l, x, child: false);
    expect(a('BP', '120/80'), isNull);
    expect(a('BP', '80/120'), isNotNull);
    expect(a('BP', '120'), isNotNull);
    expect(a('Temp °F', '110.2'), isNotNull);
    expect(a('Temp °F', '38.5'), contains('°C'));
    expect(a('SpO2 %', '980'), isNotNull);
    expect(a('Pulse', ''), isNull);
    expect(a('Height cm', '165'), isNull);
    expect(a('Height cm', '5.6'), contains('feet'));
    expect(a('Height cm', '1650'), isNotNull);
    expect(vitalProblem('Height cm', '70', child: true), isNull);
    final v = Visit(id: 'v', patientId: 'p', date: DateTime(2026, 12, 19), vitals: {'Height cm': '165', 'Weight kg': '61'});
    Patient aged(int x) => Patient(id: 'p', name: 'T', phone: '', age: x, ageOn: v.date, sex: 'Male');
    expect((bmiText(v, aged(40)), bmiText(v, aged(10))), ('22.4', ''));
    List<String> notes(String sex, int age, String kg, String waist) => [
          for (final x in bodyNotes(
              Visit(id: 'v', patientId: 'p', date: v.date, vitals: {'Height cm': '100', 'Weight kg': kg, 'Waist cm': waist}),
              Patient(id: 'p', name: 'T', phone: '', age: age, ageOn: v.date, sex: sex)))
            x.text.split(' (').first
        ];
    // At 100 cm the BMI equals the weight; 25 kg is the lowest weight taken without a question.
    expect(notes('Male', 40, '25', '89.9'), ['BMI 25.0: Obese', 'Waist 89.9 cm: Normal']);
    expect(notes('Male', 40, '', '90'), ['Waist 90 cm: High']);
    expect(notes('Female', 40, '', '79'), ['Waist 79 cm: Normal']);
    expect(notes('Female', 40, '', '80'), ['Waist 80 cm: High']);
    expect(notes('Other', 40, '', '95'), isEmpty);
    expect(notes('Male', 40, '', '36'), isEmpty);
    expect(notes('Male', 10, '30', '95'), isEmpty);
    String word(String kg) => bodyNotes(
            Visit(id: 'v', patientId: 'p', date: v.date, vitals: {'Height cm': '200', 'Weight kg': kg}), aged(40))
        .single
        .text;
    expect([for (final kg in ['73.6', '74', '91.6', '92', '99.6', '100']) word(kg)], [
      'BMI 18.4: Underweight', 'BMI 18.5: Normal', 'BMI 22.9: Normal', 'BMI 23.0: Overweight', 'BMI 24.9: Overweight',
      'BMI 25.0: Obese',
    ]);
    expect(a('Waist cm', '36'), contains('inches'));
    expect(a('Waist cm', '94'), isNull);
    expect(vitalProblem('Waist cm', '48', child: true), isNull);
    v.vitals['Height cm'] = '16';
    expect(bmiText(v, aged(40)), '');
    expect(vitalProblem('Weight kg', '12', child: true), isNull);
    expect(vitalProblem('SpO2 %', '101', child: true), isNotNull);
  });

  group('dose text', () {
    RxItem item(String id, String dose, int days) => RxItem(medicine: meds[id]!, dose: dose, days: days);
    test('English and Hindi', () {
      expect(doseText(item('para', '1-1-1', 3)),
          (en: '1 tablet morning, afternoon and night, after food, for 3 days', hi: '1 गोली सुबह, दोपहर और रात, खाने के बाद, 3 दिन तक'));
      expect(doseText(item('ator', '0-0-1', 30)), (en: '1 tablet at night, for 30 days', hi: '1 गोली रात को, 30 दिन तक'));
      expect(doseText(item('azi', '1-0-0', 3)).en, '1 tablet in the morning, for 3 days');
      expect(doseText(item('amox', '1-1-1', 5)).hi, startsWith('1 कैप्सूल'));
      expect(doseText(item('para', 'SOS', 3)).en, endsWith('6 hours apart, up to 3 days'));
    });
    test('is empty when incomplete, and every starting medicine is complete', () {
      expect(doseText(item('para', '', 3)).en, '');
      expect(doseText(item('para', '1-0-1', 0)).en, '');
      expect(doseText(item('azi', 'SOS', 3)).en, '');
      for (final m in meds.values) {
        expect(doseText(startItem(m)).en, isNotEmpty, reason: m.salt);
        expect(doseText(startItem(m)).hi, isNotEmpty, reason: m.salt);
        expect(doseText(startItem(m, child: true)).en, isEmpty, reason: 'no adult dose for a child: ${m.salt}');
      }
    });
  });

  test('printing is blocked until everything needed is there', () {
    final p = patient(allergies: ['Penicillin']);
    final v = Visit(id: 'v', patientId: 'p', date: DateTime.now(), rx: [startItem(meds['amox']!)]);
    expect(prescriptionBlocks(v, p, DoctorProfile()), hasLength(3));
    v
      ..rx = [startItem(meds['para']!)]
      ..diagnosis = 'Viral fever';
    expect(prescriptionBlocks(v, p, DoctorProfile(name: 'A', qualifications: 'B', registration: 'C')), isEmpty);
  });

  test('age moves on with the years', () {
    final p = patient(age: 17)..ageOn = DateTime(2025, 6, 10);
    expect(p.ageAt(DateTime(2026, 6, 9)), 17);
    expect(p.isChildAt(DateTime(2026, 6, 10)), isFalse);
  });

  test('records survive a restart, and a failed save is reported', () async {
    final store = FailingStore();
    final app = AppState(store);
    await app.load();
    await app.savePatient(patient());
    final v = app.startVisit('p');
    app.edit(v, (v) => v.vitals['BP'] = '120/80');
    app.addItems(v, [startItem(meds['para']!)..brand = 'Dolo 650']);
    await app.flush(v);
    await app.removeMedicine('amox');

    final again = AppState(store);
    await again.load();
    expect(again.visits[v.id]!.toJson(), v.toJson());
    expect(again.patients['p']!.toJson(), app.patients['p']!.toJson());
    expect(again.medicines.containsKey('amox'), isFalse, reason: 'deleted drafts do not come back');

    store.fail = true;
    await app.flush(v);
    expect(app.saveFailed, isTrue);
    store.fail = false;
    await app.savePatient(patient());
    expect(app.saveFailed, isTrue, reason: 'another save does not hide the lost one');
    await app.flush(v);
    expect(app.saveFailed, isFalse);
  });
}
