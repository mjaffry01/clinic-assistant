import 'dart:io';

import 'package:clinic_app/app_state.dart';
import 'package:clinic_app/generics.dart';
import 'package:clinic_app/medicine_list.dart';
import 'package:clinic_app/models.dart';
import 'package:clinic_app/rules.dart';
import 'package:clinic_app/search.dart';
import 'package:clinic_app/seed.dart';
import 'package:clinic_app/store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final drugCodeNames = readMedicineList(File('../medicine-list/ClinicAssistantMedicineList.txt').readAsStringSync())!;
  test('every everyday word finds something, and every name it points to exists', () {
    final names = [...genericNames, ...drugCodeNames, for (final m in draftMedicines()) m.salt];
    for (final MapEntry(:key, :value) in everydayWords.entries) {
      for (final k in key) {
        expect(names.where(MedicineSearch(k).matches), isNotEmpty, reason: k);
      }
for (final v in value) {
        expect(names.any((n) => RegExp('\\b${RegExp.escape(plainName(v))}').hasMatch(plainName(n))), isTrue, reason: v);
      }
    }
  });

  test('"liver tonic" finds liver medicines, and they stay findable once in the doctor\'s list', () async {
    final a = AppState(MemoryStore());
    await a.load();
    a.extraNames = drugCodeNames;
    for (final q in ['liver', 'Liver tonic', 'tonic for liver']) {
      expect(a.findGenerics(q), contains('Silymarin Tablet 140 mg'), reason: q);
      expect(a.findGenerics(q).any((n) => n.contains('Multivitamin')), isFalse, reason: q);
    }
    await a.saveMedicine(Medicine(id: 's', salt: 'Silymarin Tablet 140 mg'));
    expect(a.findMedicines('liver tonic').map((m) => m.id), ['s']);
  });

  test('"kidney" and words used together are understood', () async {
    final a = AppState(MemoryStore());
    await a.load();
    a.extraNames = drugCodeNames;
    bool has(String q, String name) => a.findGenerics(q).any((n) => plainName(n).contains(name));
    for (final q in ['kidney', 'kidney med', 'kidney failure', 'renal']) {
      expect(has(q, 'sevelamer'), isTrue, reason: q);
      expect(has(q, 'torsemide'), isTrue, reason: q);
    }
    expect(has('brain', 'levetiracetam') && has('brain medicine', 'citicoline') && has('brain stroke', 'clopidogrel'), isTrue);
    expect(has('kidney stone', 'potassium citrate'), isTrue);
    expect(has('kidney stone', 'sevelamer'), isFalse);
    expect(has('blood sugar', 'metformin'), isTrue);
    expect(has('blood sugar', 'ferrous'), isFalse);
    expect(has('high blood pressure', 'amlodipine'), isTrue);
    expect(has('heartburn', 'pantoprazole'), isTrue);
    expect(has('heartburn', 'clopidogrel'), isFalse);
    expect(a.findGenerics('eye tobramycin'), isNotEmpty);
    expect(a.findGenerics('eye tobramycin').map(plainName), everyElement(contains('tobramycin')));
  });

  test('other words still narrow it down, and salt names still work', () async {
    final a = AppState(MemoryStore());
    await a.load();
    a.extraNames = drugCodeNames;
    expect(a.findGenerics('cough syrup'), everyElement(contains(RegExp('syrup', caseSensitive: false))));
    expect(a.findMedicines('iron').map((m) => m.id), containsAll(['iron', 'ironsyr']));
    expect(a.findGenerics('blood').any((n) => n.contains('Buspirone')), isFalse, reason: 'whole words only');
    expect(a.findMedicines('dolo').single.id, 'para');
    expect(a.findMedicines(''), isEmpty);
    expect(MedicineSearch('gastro').everyday, isNull);
  });
}
