import 'dart:io';

import 'package:clinic_app/app_state.dart';
import 'package:clinic_app/generics.dart';
import 'package:clinic_app/medicine_list.dart';
import 'package:clinic_app/models.dart';
import 'package:clinic_app/rules.dart';
import 'package:clinic_app/store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final drugCodeNames = readMedicineList(File('../medicine-list/ClinicAssistantMedicineList.txt').readAsStringSync())!;
  late AppState a;
  setUp(() async {
    a = AppState(MemoryStore());
    await a.load();
    a.extraNames = drugCodeNames;
  });

  test('the two lists together hold more than 11,000 names, with no repeats', () {
    final all = [...genericNames, ...drugCodeNames];
    expect(all.length, greaterThan(11000));
    expect(all.map((n) => n.toLowerCase()).toSet().length, all.length);
    expect(drugCodeNames.where((n) => n.trim() != n || n.length < 5), isEmpty);
    expect(a.medicines.length, lessThan(40), reason: 'they are suggestions, not the doctor\'s medicines');
  });

  test('Indian and American spellings find the same medicines', () {
    expect(drugCodeNames.where((n) => RegExp('acetaminophen|albuterol', caseSensitive: false).hasMatch(n)), isEmpty);
    for (final (x, y) in const [
      ('paracetamol', 'acetaminophen'), ('salbutamol', 'albuterol'), ('levosalbutamol', 'levalbuterol'),
      ('adrenaline', 'epinephrine'), ('noradrenaline', 'norepinephrine'), ('amoxycillin', 'amoxicillin'),
      ('frusemide', 'furosemide'), ('lignocaine', 'lidocaine'), ('aciclovir', 'acyclovir'),
      ('glibenclamide', 'glyburide'), ('rifampicin', 'rifampin'),
    ]) {
      expect(a.findGenerics(x), isNotEmpty, reason: x);
      expect(a.findGenerics(x).toSet(), a.findGenerics(y).toSet(), reason: x);
    }
    expect(a.findGenerics('co-trimoxazole'), contains('Sulfamethoxazole 400 mg and trimethoprim 80 mg oral tablet'));
  });

  test('an allergy is caught whichever way the salt is spelled', () {
    Patient p(List<String> g, [String other = '']) => Patient(
        id: 'p', name: 'T', phone: '', sex: 'Male', age: 40, ageOn: DateTime(2026), allergies: g, otherAllergy: other);
    for (final (typed, salt) in const [
      ('Paracetamol', 'Acetaminophen 500 mg'), ('acetaminophen', 'Paracetamol 500 mg'), ('Lignocaine', 'Lidocaine gel'),
    ]) {
      expect(allergyClash(Medicine(id: 'm', salt: salt), p([otherAllergyLabel], typed)), isNotNull, reason: typed);
    }
    for (final (word, group) in const [
      ('penicillin', 'Penicillin'), ('cillin', 'Penicillin'), ('sulfisoxazole', 'Sulfa drugs'),
      ('sulfathiazole', 'Sulfa drugs'), ('dexketoprofen', 'Painkillers (NSAIDs)'), ('tenoxicam', 'Painkillers (NSAIDs)'),
      ('sulindac', 'Painkillers (NSAIDs)'), ('aspirin', 'Painkillers (NSAIDs)'),
    ]) {
      final names = drugCodeNames.where((n) => n.toLowerCase().contains(word));
      expect(names, isNotEmpty, reason: word);
      for (final n in names) {
        expect(allergyClash(Medicine(id: 'm', salt: n), p([group])), group, reason: n);
      }
    }
    for (final n in drugCodeNames.where((n) => RegExp('alafenamide|penicillamine|(?<!sulfa.*)sulfate', caseSensitive: false).hasMatch(n))) {
      if (RegExp('sulfa(?!te)|salicyl|aspirin', caseSensitive: false).hasMatch(n)) continue;
      expect(groupInName(n), isNot(anyOf('Sulfa drugs', 'Penicillin')), reason: n);
    }
  });

  test('only things that are swallowed as tablets or capsules get ready doses', () {
    for (final n in drugCodeNames) {
      final f = formInName(n);
      if (RegExp(r'oral tablet$|orodispersible tablet$|chewable tablet$').hasMatch(n)) expect(f, 'tablet', reason: n);
      if (n.endsWith('oral capsule')) expect(f, 'capsule', reason: n);
      if (!RegExp('tablet|capsule').hasMatch(n)) expect(f, 'other', reason: n);
    }
    for (final n in const ['Capsaicin 250 microgram/g cutaneous cream', 'Salbutamol 200 microgram powder for inhalation capsule',
        'Bisacodyl 10 mg rectal suppository']) {
      expect(formInName(n), 'other', reason: n);
    }
    expect(formInName('Captopril 25 mg oral tablet'), 'tablet');
    expect(formInName('Capecitabine Tablets IP 500 mg'), 'tablet');
  });

  test('searching stays quick', () {
    a.findGenerics('warm up');
    final t = Stopwatch()..start();
    for (final q in const ['par', 'paracetamol', 'liver tonic', 'acidity', 'zzz']) {
      a.findGenerics(q);
    }
    // ignore: avoid_print
    print('average search: ${t.elapsedMicroseconds / 5000} ms');
    expect(t.elapsedMilliseconds / 5, lessThan(100));
    for (final q in const ['paracetamol', 'liver tonic', 'telmisartan', 'cough']) {
      final r = a.findGenerics(q);
      // ignore: avoid_print
      print('$q (${r.length}): ${r.take(8).join(' | ')}');
    }
  });
}
