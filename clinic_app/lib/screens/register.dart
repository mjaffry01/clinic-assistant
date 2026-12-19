import 'package:flutter/material.dart' hide Page;

import '../app_state.dart';
import '../models.dart';
import '../rules.dart';
import '../seed.dart';
import '../ui.dart';
import 'allergy.dart';
import 'patient.dart';

/// Registers a new patient, or edits [existing].
class RegisterScreen extends StatefulWidget {
  final Patient? existing;
  const RegisterScreen({super.key, this.existing});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  late final Patient? _old = widget.existing;
  late final int? _oldAge = _old?.ageAt(DateTime.now());
  late var _phone = _old?.phone ?? '';
  late var _name = _old?.name ?? '';
  late var _dob = _old?.dobDigits ?? '';
  late var _age = _oldAge?.toString() ?? '';
  late var _sex = _old?.sex ?? '';
  late var _guardian = _old?.guardian ?? '';
  late var _language = _old?.language ?? 'Hindi';
  late var _food = _old?.food ?? '';
  late final _allergies = [for (final a in _old?.allergyList ?? const <Allergy>[]) a.copy()];
  late var _allergyStatus = _old?.allergyStatus ?? '';
  late final _illnesses = [...?_old?.illnesses];
  late var _regular = _old?.regularMedicines ?? '';
  late var _consent = _old?.consentOn != null;
  var _missing = <String>[];

  /// A record from before the app asked for the date of birth can keep its age.
  bool get _ageOnly => _old != null && _old.dob == null && _dob.isEmpty;

  int? get _years {
    if (!_ageOnly) {
      final d = readDob(_dob);
      return d == null ? null : (Patient(id: '', name: '', phone: '', age: 0, ageOn: d, sex: '')).ageAt(DateTime.now());
    }
    final n = int.tryParse(_age.trim());
    return n != null && n >= 0 && n <= 120 ? n : null;
  }

  bool get _child => _years != null && _years! < 18;

  void _set(VoidCallback f) => setState(() {
        f();
        _missing = [];
      });

  Future<void> _save({required bool addToday}) async {
    final missing = [
      if (!RegExp(r'^\d{10}$').hasMatch(_phone.trim())) 'a 10-digit mobile number',
      if (_name.trim().isEmpty) 'name',
      if (_years == null) _ageOnly ? 'age in years (0 to 120)' : 'date of birth as 8 digits, for example 15081984',
      if (_sex.isEmpty) 'sex',
      if (_child && _guardian.trim().isEmpty) "parent or guardian's name",
      if (_allergyStatus.isEmpty) 'allergy, or "None known"',
      if (!_consent) 'consent',
    ];
    if (missing.isNotEmpty) {
      setState(() => _missing = missing);
      return;
    }
    final app = AppScope.read(context), nav = Navigator.of(context), now = DateTime.now();
    final sameAge = _old != null && _years == _oldAge;
    final p = Patient(
      id: _old?.id ?? newId(),
      name: _name.trim(),
      phone: _phone.trim(),
      age: sameAge ? _old.age : _years!,
      ageOn: sameAge ? _old.ageOn : now,
      sex: _sex,
      guardian: _child ? _guardian.trim() : '',
      language: _language,
      summary: _old?.summary ?? '',
      summaryOn: _old?.summaryOn,
      allergyStatus: _allergyStatus,
      allergyList: _allergies,
      illnesses: _illnesses,
      regularMedicines: _regular.trim(),
      food: _food,
      consentOn: _old?.consentOn ?? now,
    );
    if (readDob(_dob) case final d?) p.setDob(d);
    await app.savePatient(p);
    if (addToday) app.startVisit(p.id);
    if (!mounted) return;
    if (_old != null) {
      nav.pop();
    } else {
      nav.pushReplacement(MaterialPageRoute(builder: (_) => PatientScreen(p.id)));
    }
  }

  void _setStatus(String status) => _set(() {
        _allergyStatus = status;
        _allergies.clear();
      });

  void _toggleGroup(String group) => _set(() {
        final old = _allergies.where((a) => a.group == group).firstOrNull;
        old == null ? _allergies.add(Allergy(group: group)) : _allergies.remove(old);
        _allergyStatus = _allergies.isEmpty ? '' : allergyRecorded;
      });

  Future<void> _editAllergy(Allergy? old) async {
    final a = await Navigator.of(context)
        .push<Allergy>(MaterialPageRoute(builder: (_) => AllergyScreen(existing: old?.copy())));
    if (a == null || !mounted) return;
    _set(() {
      old == null ? _allergies.add(a) : _allergies[_allergies.indexOf(old)] = a;
      _allergyStatus = allergyRecorded;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final same = _phone.length == 10 ? app.withPhone(_phone, except: _old?.id) : const <Patient>[];
    Widget one(List<String> all, String value, void Function(String) pick) => Picks(
        children: [for (final x in all) Pick(x, on: value == x, onTap: () => _set(() => pick(x)))]);
    return Page(
      title: _old == null ? 'New patient' : 'Edit patient',
      back: _old == null ? 'Today' : 'Patient',
      left: [
        Panel(title: 'Who is the patient?', children: [
          Field('Mobile number',
              value: _phone,
              maxLength: 10,
              keyboard: TextInputType.phone,
              onChanged: (x) => _set(() => _phone = x.replaceAll(RegExp(r'\D'), ''))),
          for (final p in same)
            Notice(
                'This number is already registered to ${p.name}, ${p.aboutAt(DateTime.now())}. '
                'Open that record, or carry on to add a family member with the same number.',
                action: FilledButton(
                    onPressed: () => Navigator.of(context)
                        .pushReplacement(MaterialPageRoute(builder: (_) => PatientScreen(p.id))),
                    child: const Text('Open that record'))),
          Field('Full name', value: _name, onChanged: (x) => _set(() => _name = x)),
          Wrap(spacing: 16, runSpacing: 12, crossAxisAlignment: WrapCrossAlignment.end, children: [
            SizedBox(
                width: 220,
                child: Field('Date of birth, DDMMYYYY',
                    value: _dob,
                    maxLength: 8,
                    hint: '15081984',
                    keyboard: TextInputType.number,
                    onChanged: (x) => _set(() => _dob = x.replaceAll(RegExp(r'\D'), '')))),
            if (_ageOnly)
              SizedBox(
                  width: 120,
                  child: Field('Age in years',
                      value: _age,
                      maxLength: 3,
                      keyboard: TextInputType.number,
                      onChanged: (x) => _set(() => _age = x)))
            else if (readDob(_dob) case final d?)
              Text('${dateText(d)}, $_years years old', style: const TextStyle(fontWeight: FontWeight.w600)),
            one(['Male', 'Female', 'Other'], _sex, (x) => _sex = x),
          ]),
          const Text(
              'The patient opens the prescription PDF with this date. If they do not know it, agree on one, such as 1 January of the likely year, and write it down for them.',
              style: TextStyle(color: muted, fontSize: 15)),
          if (_child) Field("Parent or guardian's name", value: _guardian, onChanged: (x) => _set(() => _guardian = x)),
          const SubHeading('Patient instructions in'),
          one(['Hindi', 'English'], _language, (x) => _language = x),
          const SubHeading('Food, if known'),
          one(['Vegetarian', 'Eggs', 'Non-vegetarian'], _food, (x) => _food = _food == x ? '' : x),
        ]),
      ],
      right: [
        Panel(title: 'What must the doctor know?', children: [
          const SubHeading('Any allergy or bad reaction?'),
          Picks(children: [
            Pick(noneKnown, on: _allergyStatus == noneKnown, onTap: () => _setStatus(noneKnown)),
            Pick(allergyUnsure, on: _allergyStatus == allergyUnsure, onTap: () => _setStatus(allergyUnsure)),
            for (final g in allergyGroups)
              Pick(g, on: _allergies.any((a) => a.group == g), onTap: () => _toggleGroup(g)),
          ]),
          OutlinedButton(
              onPressed: () => _editAllergy(null), child: const Text('Add another medicine, food or other allergy')),
          for (final a in _allergies)
            AllergyCard(a,
                onEdit: () => _editAllergy(a),
                onRemove: () => _set(() {
                      _allergies.remove(a);
                      if (_allergies.isEmpty) _allergyStatus = '';
                    })),
          const SubHeading('Long-term illness, if any'),
          Picks.many(illnessList, _illnesses, (x) => _set(() => toggleIn(_illnesses, x))),
          Field('Regular medicines, if any', value: _regular, onChanged: (x) => _set(() => _regular = x)),
        ]),
        Panel(children: [
          Material(
            type: MaterialType.transparency,
            child: CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _consent,
            onChanged: _old?.consentOn != null ? null : (x) => _set(() => _consent = x!),
            title: Text('${_child ? 'The parent or guardian' : 'The patient'} agrees that the clinic keeps these records.'),
            ),
          ),
          if (_missing.isNotEmpty) Notice('Still needed: ${_missing.join(', ')}.', tone: Tone.bad),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
                onPressed: () => _save(addToday: _old == null),
                child: Text(_old == null ? "Register and add to today's list" : 'Save changes')),
          ),
        ]),
      ],
    );
  }
}
