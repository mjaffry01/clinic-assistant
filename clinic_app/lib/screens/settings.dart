import 'package:flutter/material.dart' hide Page;

import '../app_state.dart';
import '../models.dart';
import '../regulatory.dart';
import '../rules.dart';
import '../ui.dart';
import 'assistant_panel.dart';
import 'complaints.dart';
import 'guide.dart';
import 'lock_screen.dart';
import 'template.dart';
import 'update_notice.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final _profile = DoctorProfile.fromJson(AppScope.read(context).profile.toJson());
  var _saved = false;

  Future<void> _confirmDelete(String what, Future<void> Function() delete, {String detail = 'Past prescriptions are not changed.'}) async {
    if (await confirmRemove(context, 'Delete $what?', detail)) await delete();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final medicines = app.medicines.values.toList()..sort((a, b) => a.salt.compareTo(b.salt));
    final templates = app.templates.values.toList()..sort((a, b) => a.name.compareTo(b.name));
    Widget field(String label, String value, void Function(String) set, {int lines = 1}) => Field(label,
        value: value,
        lines: lines,
        onChanged: (x) => setState(() {
              set(x);
              _saved = false;
            }));
    Widget row(String title, String detail, {VoidCallback? edit, required VoidCallback delete}) => Container(
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: line))),
          padding: const EdgeInsets.only(top: 10),
          child: Row(children: [
            Expanded(
              child: InkWell(
                onTap: edit,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (detail.isNotEmpty) Text(detail, style: const TextStyle(color: muted, fontSize: 15)),
                ]),
              ),
            ),
            if (edit != null)
              TextButton(onPressed: edit, child: Text('Edit', semanticsLabel: 'Edit $title')),
            TextButton(
                onPressed: delete,
                child: Text('Delete', semanticsLabel: 'Delete $title', style: const TextStyle(color: red))),
          ]),
        );

    return Page(
      title: 'Settings',
      back: 'Today',
      left: [
        Panel(title: 'Doctor and letterhead', children: [
          field("Doctor's name", _profile.name, (x) => _profile.name = x),
          field('Qualifications', _profile.qualifications, (x) => _profile.qualifications = x),
          field('NMC or State registration number', _profile.registration, (x) => _profile.registration = x),
          field('Clinic name', _profile.clinic, (x) => _profile.clinic = x),
          field('Address', _profile.address, (x) => _profile.address = x, lines: 2),
          field('Phone', _profile.phone, (x) => _profile.phone = x),
          field('Timings', _profile.timings, (x) => _profile.timings = x),
          FilledButton(
              onPressed: () async {
                await app.saveProfile(DoctorProfile.fromJson(_profile.toJson()));
                if (mounted) setState(() => _saved = !app.saveFailed);
              },
              child: const Text('Save letterhead')),
          if (_saved) const Notice('Letterhead saved.', tone: Tone.good),
        ]),
        const Panel(title: 'Updates', children: [UpdateNotice(inSettings: true)]),
        const LockPanel(),
        const AssistantSettings(),
        const AssistantCalls(),
        const ComplaintButtonsPanel(),
        Panel(title: 'Templates', children: [
          const Text('Tap a template to read it in full and change it. Every earlier copy is kept.',
              style: TextStyle(color: muted)),
          FilledButton(onPressed: () => push(context, const TemplateScreen()), child: const Text('Add a template')),
          for (final t in templates)
            row(
                t.name,
                [...t.rx.map((r) => r.medicine.salt), ...t.tests, ...t.diets.map((d) => '$d diet'), ...t.moves]
                    .join(', '),
                edit: () => push(context, TemplateScreen(existing: t)),
                delete: () => _confirmDelete('the template "${t.name}"', () => app.removeTemplate(t.id),
                    detail: 'You can bring it back below. Past prescriptions are not changed.')),
          if (app.deletedTemplates.isNotEmpty) const SubHeading('Deleted templates'),
          for (final t in app.deletedTemplates)
            Row(children: [
              Expanded(child: Text(t.name)),
              TextButton(
                  onPressed: () => app.saveTemplate(t),
                  child: Text('Bring back', semanticsLabel: 'Bring back ${t.name}')),
            ]),
        ]),
        if (app.patients.keys.any(AppState.isSample))
          Panel(title: 'Sample patients', children: [
            const Text('Made-up patients for trying the app.', style: TextStyle(color: muted)),
            OutlinedButton(
                onPressed: () => _confirmDelete('the sample patients', app.removeSamples,
                    detail: 'The sample patients and all their visits are deleted. Your own patients are not changed.'),
                child: const Text('Remove sample patients', style: TextStyle(color: red))),
          ]),
      ],
      right: [
        Panel(title: 'Medicines', children: [
          const Notice(
              'The starting medicines, doses, templates and Hindi wording are drafts. The doctor must check them all before use.',
              tone: Tone.warn),
          if (app.extraNames.isNotEmpty)
            Text('Search also suggests ${app.extraNames.length} names from Common Drug Codes for India, © 2019 C-DAC, Pune, '
                'CC BY 4.0, with changes. For use within India only.',
                style: const TextStyle(color: muted)),
          FilledButton(onPressed: () => push(context, const MedicineScreen()), child: const Text('Add a medicine')),
          for (final m in medicines)
            row(
                m.salt,
                [
                  if (m.brands.isNotEmpty) m.brands.join(', '),
                  if (m.allergyGroup == null) 'Allergy group not set',
                ].join(' · '),
                edit: () => push(context, MedicineScreen(existing: m)),
                delete: () => _confirmDelete(m.salt, () => app.removeMedicine(m.id))),
        ]),
      ],
    );
  }
}

class MedicineScreen extends StatefulWidget {
  final Medicine? existing;

  /// What the doctor had typed, and where the back button leads.
  final String name, back;
  const MedicineScreen({super.key, this.existing, this.name = '', this.back = 'Settings'});
  @override
  State<MedicineScreen> createState() => _MedicineScreenState();
}

/// The form that a name such as "Azithromycin Tablets IP 250 mg" gives away.
class _MedicineScreenState extends State<MedicineScreen> {
  static const _patterns = ['1-0-0', '0-1-0', '0-0-1', '1-0-1', '1-1-0', '1-1-1'];
  late final _m = widget.existing == null
      ? Medicine(
          id: newId(),
          salt: widget.name,
          form: formInName(widget.name),
          allergyGroup: groupInName(widget.name),
          doses: [],
          brands: [])
      : Medicine.fromJson(widget.existing!.toJson());
  late var _brands = _m.brands.join(', ');
  late var _days = _m.days.join(', ');
  late final _doses = _m.doses.where((d) => d != 'SOS').toList();
  var _missing = <String>[];

  Future<void> _save() async {
    final app = AppScope.read(context), nav = Navigator.of(context);
    final days = [for (final x in _days.split(',')) int.tryParse(x.trim())];
    final other = _m.form == 'other';
    final salt = _m.salt.trim().toLowerCase();
    final missing = [
      if (salt.isEmpty) 'the salt and strength',
      if (app.medicines.values.any((x) => x.id != _m.id && x.salt.toLowerCase() == salt))
        'a different salt or strength, because this one is already in the list',
      if (!other && days.any((d) => d == null || d < 1 || d > 365)) 'days as numbers, such as 3, 5, 7',
    ];
    if (missing.isNotEmpty) {
      setState(() => _missing = missing);
      return;
    }
    _m
      ..salt = _m.salt.trim()
      ..brands = [for (final b in _brands.split(',')) if (b.trim().isNotEmpty) b.trim()]
      ..days = other ? [] : days.cast<int>()
      ..doses = other
          ? []
          : [
              for (final d in _patterns) if (_doses.contains(d)) d,
              if (_m.sosEn.trim().isNotEmpty) 'SOS',
            ];
    if (!other) {
      _m
        ..fixedEn = ''
        ..fixedHi = '';
    }
    await app.saveMedicine(_m);
    if (mounted) nav.pop(_m);
  }

  @override
  Widget build(BuildContext context) {
    void set(VoidCallback f) => setState(() {
          f();
          _missing = [];
        });
    final other = _m.form == 'other';
    return Page(
      title: widget.existing == null ? 'Add a medicine' : 'Edit medicine',
      back: widget.back,
      left: [
        Panel(children: [
          Field('Salt and strength',
              value: _m.salt, hint: 'Such as: Paracetamol 500 mg', onChanged: (x) => set(() => _m.salt = x)),
          for (final a in regAlerts(_m))
            Notice('India drug regulatory alert. ${a.text}', tone: a.blocks ? Tone.bad : Tone.warn),
          GuideView(_m),
          Field('Your brands, separated by commas', value: _brands, onChanged: (x) => set(() => _brands = x)),
          const SubHeading('Allergy group'),
          Picks(children: [
            for (final g in allergyGroups)
              Pick(g, on: _m.allergyGroup == g, onTap: () => set(() => _m.allergyGroup = g)),
            Pick('None of these', on: _m.allergyGroup == '', onTap: () => set(() => _m.allergyGroup = '')),
          ]),
          const SubHeading('Form'),
          Picks(children: [
            for (final (id, label) in const [
              ('tablet', 'Tablet'),
              ('capsule', 'Capsule'),
              ('other', 'Syrup, cream or other'),
            ])
              Pick(label, on: _m.form == id, onTap: () => set(() => _m.form = id)),
          ]),
          if (other) ...[
            Field('Usual instruction, or leave empty to write it each time',
                value: _m.fixedEn, onChanged: (x) => set(() => _m.fixedEn = x)),
            Field('The same in Hindi', value: _m.fixedHi, onChanged: (x) => set(() => _m.fixedHi = x)),
          ] else ...[
            const SubHeading('Usual doses for adults (morning-afternoon-night)'),
            Picks.many(_patterns, _doses, (x) => set(() => toggleIn(_doses, x))),
            const SubHeading('With food?'),
            Picks(children: [
              for (final f in ['', 'before food', 'after food', 'on an empty stomach'])
                Pick(f.isEmpty ? 'Does not matter' : f, on: _m.food == f, onTap: () => set(() => _m.food = f)),
            ]),
            Field('Usual number of days, separated by commas', value: _days, onChanged: (x) => set(() => _days = x)),
            Field('"Only when needed" (SOS) instruction, if any',
                value: _m.sosEn,
                hint: 'Such as: 1 tablet only when needed, at least 6 hours apart',
                onChanged: (x) => set(() => _m.sosEn = x)),
            Field('The same in Hindi', value: _m.sosHi, onChanged: (x) => set(() => _m.sosHi = x)),
          ],
          if (_missing.isNotEmpty) Notice('Please enter ${_missing.join('; ')}.', tone: Tone.bad),
          FilledButton(onPressed: _save, child: const Text('Save medicine')),
        ]),
      ],
    );
  }
}
