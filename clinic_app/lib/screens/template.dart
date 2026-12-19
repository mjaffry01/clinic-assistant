import 'package:flutter/material.dart' hide Page;

import '../app_state.dart';
import '../models.dart';
import '../regulatory.dart';
import '../rules.dart';
import '../seed.dart';
import '../ui.dart';
import 'guide.dart';
import 'visit.dart';

/// Everything a template puts on a prescription, in words.
List<String> templateLines(Template t) => [
      for (final r in t.rx)
        [r.medicine.salt, if (r.brand.isNotEmpty) '(${r.brand})', if (doseText(r).en.isNotEmpty) '– ${doseText(r).en}'].join(' '),
      if (t.tests.isNotEmpty) 'Tests: ${t.tests.join(', ')}',
      for (final (kind, names) in [('diet', t.diets), ('move', t.moves)])
        for (final x in names)
          if (adviceText(t.texts, kind, x) case (final en, final hi)?) '$x: ${[en, if (hi.isNotEmpty) hi].join('\n')}',
      for (final (label, x) in [('Other diet advice', t.dietNote), ('Other exercise advice', t.moveNote), ('Advice', t.advice)])
        if (x.trim().isNotEmpty) '$label: ${x.trim()}',
    ];

/// Shows a template in full, so the doctor can read it, change any of it and go back to an earlier copy.
class TemplateScreen extends StatefulWidget {
  final Template? existing;
  const TemplateScreen({super.key, this.existing});
  @override
  State<TemplateScreen> createState() => _TemplateScreenState();
}

class _TemplateScreenState extends State<TemplateScreen> {
  late var _t = Template.fromJson((widget.existing ?? Template(id: newId(), name: '')).toJson());
  var _query = '', _group = testGroups.keys.first;
  String? _problem, _from;
  var _changed = false;

  void _set(VoidCallback f) => setState(() {
        f();
        _changed = true;
        _problem = null;
      });

  void _add(Medicine m) {
    if (regAlert(m) case final a? when a.blocks) {
      setState(() => _problem = '${m.salt} was not added. ${a.text}');
      return;
    }
    _set(() {
      if (!_t.rx.any((r) => r.medicine.salt.toLowerCase() == m.salt.toLowerCase())) _t.rx = [..._t.rx, startItem(m)];
      _query = '';
    });
  }

  Future<void> _save() async {
    final app = AppScope.read(context), nav = Navigator.of(context), messenger = ScaffoldMessenger.of(context);
    final name = _t.name.trim();
    final incomplete = [for (final r in _t.rx) if (doseText(r).en.isEmpty) r.medicine.salt];
    final problem = name.isEmpty
        ? 'Give the template a name.'
        : app.templates.values.any((x) => x.id != _t.id && x.name.toLowerCase() == name.toLowerCase())
            ? 'Another template already has this name.'
            : templateLines(_t).isEmpty
                ? 'Add at least one medicine, test or piece of advice.'
                : incomplete.isNotEmpty
                    ? 'Complete the dose for ${incomplete.join(', ')}.'
                    : null;
    if (problem != null) {
      setState(() => _problem = problem);
      return;
    }
    _t
      ..name = name
      ..texts = {
        for (final e in _t.texts.entries)
          if ((e.key.startsWith('diet:') ? _t.diets : _t.moves).contains(e.key.substring(5))) e.key: e.value,
      };
    if (await app.saveTemplate(_t)) {
      nav.pop();
      messenger.showSnackBar(SnackBar(content: Text('Template "$name" saved.')));
    } else if (mounted) {
      setState(() => _problem = 'The template could not be saved. Try again.');
    }
  }

  /// Buttons for a kind of advice, and its wording for the chosen ones.
  List<Widget> _advice(String kind, Iterable<String> all, List<String> chosen) => [
        Picks.many(all, chosen, (x) => _set(() => toggleIn(chosen, x))),
        for (final x in chosen)
          if (adviceText(_t.texts, kind, x) case (final en, final hi)?) ...[
            Field('$x, in English', value: en, lines: 2, onChanged: (s) => _set(() => _t.texts['$kind:$x'] = [s, hi])),
            Field('$x, in Hindi', value: hi, lines: 2, onChanged: (s) => _set(() => _t.texts['$kind:$x'] = [en, s])),
            if (_t.texts.containsKey('$kind:$x'))
              TextButton(
                  onPressed: () => _set(() => _t.texts.remove('$kind:$x')),
                  child: Text('Use the ready wording for $x again')),
          ],
      ];

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final history = (app.templateHistory[_t.id] ?? const []).reversed.toList();
    final found = _query.trim().isEmpty ? const <Medicine>[] : app.findMedicines(_query).take(8).toList();
    final existing = app.templates.containsKey(_t.id);
    return PopScope(
      canPop: !_changed,
      onPopInvokedWithResult: (done, _) async {
        if (done) return;
        final nav = Navigator.of(context);
        if (await confirmRemove(context, 'Leave without saving?', 'Your changes to this template will be lost.',
            yes: 'Leave', no: 'Stay')) {
          _changed = false;
          if (mounted) setState(() {});
          WidgetsBinding.instance.addPostFrameCallback((_) => nav.pop());
        }
      },
      child: Page(
        title: existing ? 'Edit template' : 'New template',
        back: 'Settings',
        left: [
          Panel(children: [
            Field('Template name', value: _t.name, hint: 'Such as: Cough, adult', onChanged: (x) => _set(() => _t.name = x)),
            const Text('Templates are for adults. Do not write a patient’s name here. Changes do not alter prescriptions already written.',
                style: TextStyle(color: muted, fontSize: 15)),
          ]),
          Panel(title: 'Medicines', children: [
            for (final (i, r) in _t.rx.indexed)
              Container(
                key: ValueKey(r.medicine.salt),
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(border: Border.all(color: border), borderRadius: BorderRadius.circular(10)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10, children: [
                  Row(children: [
                    Expanded(
                        child: Text(r.medicine.salt.toUpperCase(),
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                    TextButton(
                        onPressed: () => _set(() => _t.rx = [..._t.rx]..removeAt(i)),
                        child: Text('Remove',
                            semanticsLabel: 'Remove ${r.medicine.salt}', style: const TextStyle(color: red))),
                  ]),
                  RegLine(r.medicine),
                  GuideView(r.medicine),
                  DoseEditor(r, adult: true, hindi: true, onEdit: (f) => _set(() => f(r))),
                ]),
              ),
            Field('Add a medicine from your list', value: _query, onChanged: (x) => setState(() => _query = x)),
            if (_query.trim().isNotEmpty && found.isEmpty)
              const Text('No match. Add it to your medicine list in Settings first.', style: TextStyle(color: muted)),
            Picks(children: [
              for (final m in found) OutlinedButton(onPressed: () => _add(m), child: Text('Add ${m.salt}')),
            ]),
          ]),
          Panel(title: 'Tests', children: [
            Picks(children: [
              for (final g in testGroups.keys) Pick(g, on: _group == g, onTap: () => setState(() => _group = g)),
            ]),
            SubHeading(_group),
            Picks.many(testGroups[_group]!, _t.tests, (x) => _set(() => toggleIn(_t.tests, x))),
            if (_t.tests.isNotEmpty) ...[
              const SubHeading('In this template. Tap one to remove it.'),
              Picks.many([..._t.tests], _t.tests, (x) => _set(() => toggleIn(_t.tests, x))),
            ],
          ]),
        ],
        right: [
          Panel(title: 'Diet', children: [
            ..._advice('diet', dietText.keys, _t.diets),
            Field('Other diet advice', value: _t.dietNote, lines: 2, onChanged: (x) => _set(() => _t.dietNote = x)),
          ]),
          Panel(title: 'Exercise and yoga', children: [
            ..._advice('move', moveText.keys, _t.moves),
            Field('Other exercise advice', value: _t.moveNote, lines: 2, onChanged: (x) => _set(() => _t.moveNote = x)),
          ]),
          Panel(title: 'Advice for the patient', children: [
            Field('Advice', value: _t.advice, lines: 3, onChanged: (x) => _set(() => _t.advice = x)),
          ]),
          Panel(children: [
            if (_from != null) Notice('This is the copy from $_from. Save to use it.', tone: Tone.info),
            if (_problem != null) Notice(_problem!, tone: Tone.bad),
            Picks(children: [
              FilledButton(onPressed: _save, child: const Text('Save template')),
              if (existing)
                TextButton(
                    onPressed: () async {
                      final nav = Navigator.of(context);
                      if (!await confirmRemove(context, 'Delete "${app.templates[_t.id]!.name}"?',
                          'You can bring it back from Settings. Past prescriptions are not changed.')) {
                        return;
                      }
                      await app.removeTemplate(_t.id);
                      if (mounted) setState(() => _changed = false);
                      WidgetsBinding.instance.addPostFrameCallback((_) => nav.pop());
                    },
                    child: const Text('Delete template', style: TextStyle(color: red))),
            ]),
          ]),
          Panel(title: 'Earlier copies', children: [
            if (history.isEmpty)
              const Text('None yet. Each time you save a change, the copy before it is kept here.', style: TextStyle(color: muted)),
            for (final (i, h) in history.indexed)
              if ((DateTime.parse(h['on']), Template.fromJson(Map<String, dynamic>.from(h['template']))) case (final on, final old))
                ExpansionTile(
                  key: ValueKey('$i ${h['on']}'),
                  tilePadding: EdgeInsets.zero,
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  shape: const Border(top: BorderSide(color: line)),
                  collapsedShape: const Border(top: BorderSide(color: line)),
                  title: Text(old.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('In use until ${dateText(on)}, ${timeText(on)}', style: const TextStyle(color: muted)),
                  children: [
                    Text(templateLines(old).join('\n')),
                    const SizedBox(height: 8),
                    OutlinedButton(
                        onPressed: () => _set(() {
                              _t = Template.fromJson(old.toJson());
                              _from = '${dateText(on)}, ${timeText(on)}';
                            }),
                        child: const Text('Use this copy')),
                    const SizedBox(height: 12),
                  ],
                ),
          ]),
        ],
      ),
    );
  }
}
