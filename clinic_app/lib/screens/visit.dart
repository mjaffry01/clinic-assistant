import 'package:flutter/material.dart' hide Page;

import '../app_state.dart';
import '../assistant.dart';
import '../models.dart';
import '../references.dart';
import '../regulatory.dart';
import '../rules.dart';
import '../rx_checks.dart';
import '../search.dart';
import '../seed.dart';
import '../ui.dart';
import 'assistant_panel.dart';
import 'complaints.dart';
import 'guide.dart';
import 'preview.dart';
import 'settings.dart';

class VisitScreen extends StatefulWidget {
  final String id;
  final AddResult? message;
  const VisitScreen(this.id, {super.key, this.message});
  @override
  State<VisitScreen> createState() => _VisitScreenState();
}

/// A name from the government lists, as far as the checks need it.
Medicine named(String salt) => Medicine(id: '', salt: salt, form: formInName(salt));

class _VisitScreenState extends State<VisitScreen> {
  final _checked = <String>{};
  var _group = testGroups.keys.first;
  var _query = '';
  late AddResult? _message = widget.message;
  var _report = '';

  /// Takes back what the last message says was added.
  VoidCallback? _undo;

  AppState get _app => AppScope.read(context);
  Visit get _v => _app.visits[widget.id]!;
  void _edit(void Function(Visit v) f) => _app.edit(_v, f);

  @override
  void initState() {
    super.initState();
    // Readings entered earlier are checked as soon as the visit opens.
    _checked.addAll(AppScope.read(context).visits[widget.id]!.vitals.keys);
  }

  /// Remembers the visit before [change], so that everything it added can be removed in one tap.
  AddResult _tracked(AddResult Function() change) {
    final before = Visit.fromJson(_v.toJson()), result = change(), after = Visit.fromJson(_v.toJson());
    _undo = result.added.isEmpty
        ? null
        : () {
            _edit((v) {
              final had = {for (final r in before.rx) r.medicine.salt}, added = {for (final r in after.rx) r.medicine.salt}.difference(had);
              v.rx.removeWhere((r) => added.contains(r.medicine.salt));
              for (final (now, was, then) in [
                (v.tests, before.tests, after.tests),
                (v.diets, before.diets, after.diets),
                (v.moves, before.moves, after.moves),
              ]) {
                now.removeWhere((x) => then.contains(x) && !was.contains(x));
              }
              // Words the doctor has changed since are left alone.
              if (v.advice == after.advice) v.advice = before.advice;
              if (v.dietNote == after.dietNote) v.dietNote = before.dietNote;
              if (v.moveNote == after.moveNote) v.moveNote = before.moveNote;
            });
            setState(() => _message = _undo = null);
          };
    return result;
  }

  void _removeSalt(String salt) {
    _message = _undo = null;
    _edit((v) => v.rx.removeWhere((r) => r.medicine.salt.toLowerCase() == salt.toLowerCase()));
  }

  /// Medicines the app did not add, which the doctor can still choose.
  var _stopped = <RxItem>[];

  Future<void> _override(RxItem r) async {
    final stop = stopFor(r.medicine, _app.patients[_v.patientId]!, _v.date);
    if (stop == null) return;
    final why = await showDialog<String>(context: context, builder: (_) => _OverrideDialog(r.medicine.salt, stop));
    if (why == null || !mounted) return;
    setState(() {
      _stopped.remove(r);
      _message = null;
    });
    if (_v.rx.contains(r)) {
      _edit((v) => r
        ..overrideFor = stop
        ..overrideWhy = why);
    } else {
      _tracked(() => _app.addItems(_v, [
            r
              ..overrideFor = stop
              ..overrideWhy = why
          ]));
    }
  }

  void _add(Medicine m, {required bool child}) {
    final item = startItem(m, child: child), r = _tracked(() => _app.addItems(_v, [item]));
    setState(() {
      _stopped = [if (r.blocked.isNotEmpty) item];
      _query = '';
      _message = r.added.isEmpty && r.blocked.isEmpty ? (added: ['${m.salt} is already on the visit.'], blocked: []) : r;
    });
  }

  /// Opens the medicine page with [name] filled in. Saving puts it in the list and on this visit.
  Future<void> _addNew(String name, {required bool child}) async {
    final m = await Navigator.of(context).push<Medicine>(
        MaterialPageRoute(builder: (_) => MedicineScreen(name: name, back: 'Back to the visit')));
    if (m != null && mounted) _add(m, child: child);
  }

  Future<void> _saveTemplate() async {
    final messenger = ScaffoldMessenger.of(context);
    final name = await showDialog<String>(context: context, builder: (_) => const _NameDialog());
    if (name == null || name.trim().isEmpty) return;
    final copy = Visit.fromJson(_v.toJson());
    await _app.saveTemplate(Template(
        id: newId(),
        name: name.trim(),
        rx: [for (final r in copy.rx) r.fresh()],
        tests: copy.tests,
        diets: copy.diets,
        moves: copy.moves,
        dietNote: copy.dietNote.trim(),
        moveNote: copy.moveNote.trim(),
        texts: copy.texts,
        advice: copy.advice.trim()));
    messenger.showSnackBar(SnackBar(content: Text('Template "${name.trim()}" saved.')));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final found = app.visits[widget.id];
    if (found == null) return const SizedBox(); // removed, and the page is closing
    final v = found, p = app.patients[v.patientId]!;
    final checks = rxChecks(v, p), pages = referencesFor(v.diagnosis);
    final child = p.isChildAt(v.date);
    final last = app.history(p.id).where((x) => x.id != v.id).firstOrNull;

    String? problem(String label) {
      final value = v.vital(label);
      if (!_checked.contains(label) || v.vitalsKept[label] == value) return null;
      return vitalProblem(label, value, child: child);
    }

    final dxQuery = v.diagnosis.trim().toLowerCase();
    final dxMatches = diagnosisList.contains(v.diagnosis)
        ? const <String>[]
        : diagnosisList.where((d) => dxQuery.isEmpty || d.toLowerCase().contains(dxQuery)).take(6).toList();
    final results = app.findMedicines(_query), generics = app.findGenerics(_query);
    final typed = _query.trim(), everyday = MedicineSearch(_query).everyday;
    final templates = app.templates.values.toList()..sort((a, b) => a.name.compareTo(b.name));

    return Page(
      title: p.name,
      subtitle: [
        p.aboutAt(v.date),
        if (last != null) 'Last visit ${dateText(last.date)}, ${last.diagnosis}',
        if (p.illnesses.isNotEmpty) p.illnesses.join(', '),
      ].join(' · '),
      back: 'Back',
      showSaved: true,
      actions: [if (p.hasAllergy) AllergyBadge(p.allergyText)],
      above: [
        if (child) ...[
          const Notice(
              'This patient is under 18. The ready doses and templates are for adults, so templates are off and you write each dose yourself.',
              tone: Tone.warn),
          const SizedBox(height: 16),
        ],
      ],
      left: [
        ComplaintPanel(
            visit: v,
            patient: p,
            onEdit: (f) {
              _edit(f);
              _checked.addAll(_v.vitals.keys); // readings filled in from the notes are checked like typed ones
            }),
        Panel(title: 'Vitals', children: [
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final label in vitalLabels)
              SizedBox(
                width: 112,
                child: Field(label,
                    value: v.vitals[label] ?? '',
                    keyboard: label == 'BP'
                        ? TextInputType.datetime
                        : const TextInputType.numberWithOptions(decimal: true),
                    action: TextInputAction.next,
                    warn: problem(label) != null,
                    onLeave: () {
                      if (mounted) setState(() => _checked.add(label));
                    },
                    onChanged: (x) {
                      _checked.remove(label);
                      _edit((v) => v.vitals[label] = x);
                    }),
              ),
          ]),
          for (final x in bodyNotes(v, p))
            Text(x.text, style: TextStyle(fontWeight: FontWeight.w600, color: x.high ? amber : null)),
          if (bodyNotes(v, p).isNotEmpty)
            Text(
                'Limits for Indian adults. BMI cannot tell muscle from fat.'
                '${p.sex == 'Female' && p.ageAt(v.date) <= 55 ? ' Neither applies in pregnancy.' : ''}',
                style: const TextStyle(color: muted, fontSize: 15)),
          for (final label in vitalLabels)
            if (problem(label) case final text?)
              Notice('Check $label: ${v.vital(label)}. $text Compare it with the slip.',
                  tone: Tone.warn,
                  action: OutlinedButton(
                      onPressed: () => _edit((v) => v.vitalsKept[label] = v.vital(label)),
                      child: const Text('Reading is correct'))),
        ]),
        Panel(title: 'Examination', children: [
          Picks.many(examList, v.exam, (x) => _edit((v) => toggleIn(v.exam, x))),
          Field('Other findings', value: v.examNote, onChanged: (x) => _edit((v) => v.examNote = x)),
        ]),
        SuggestPanel(visit: v, patient: p, onEdit: _edit),
        Panel(title: 'Diagnosis', children: [
          Field('Diagnosis, set by you',
              value: v.diagnosis,
              hint: 'Type, or pick one below',
              onChanged: (x) => _edit((v) => v.diagnosis = x)),
          if (dxMatches.isNotEmpty)
            Picks(children: [
              for (final d in dxMatches) Pick(d, on: false, onTap: () => _edit((v) => v.diagnosis = d)),
            ]),
          if (v.diagnosis.trim().isNotEmpty) ...[
            const SubHeading('How sure is it?'),
            Picks(children: [
              Pick('Clinical', note: 'From history and examination', on: !v.proved, onTap: () => _edit((v) => v.provedFor = '')),
              Pick('Confirmed', note: 'A report proves it', on: v.proved, onTap: () => _edit((v) => v.provedFor = v.diagnosis)),
            ]),
            if (v.proved) ...[
              Picks(children: [
                for (final e in v.reported.entries)
                  Pick(e.key, on: v.proof == '${e.key}: ${e.value}', onTap: () => _edit((v) => v.proof = '${e.key}: ${e.value}')),
              ]),
              Field('Which report proves it, and what it shows', value: v.proof, onChanged: (x) => _edit((v) => v.proof = x)),
            ],
            if (pages.isEmpty)
              const Text('The app has no reference page for this diagnosis yet.', style: TextStyle(color: muted, fontSize: 15))
            else ...[
              const SubHeading('References for diagnosis, tests and treatment'),
              RefLinks(pages),
            ],
            Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                    onPressed: () => _edit((v) => v.diagnosis = ''),
                    child: const Text('Remove diagnosis', style: TextStyle(color: red)))),
          ],
          Field('Suspected, not proved yet. This prints too.',
              value: v.suspected, hint: 'What you still want to rule out', onChanged: (x) => _edit((v) => v.suspected = x)),
        ]),
        Panel(title: 'Tests', children: [
          const SubHeading('Show tests for'),
          Picks(children: [
            for (final g in testGroups.keys) Pick(g, on: _group == g, onTap: () => setState(() => _group = g)),
          ]),
          SubHeading(_group),
          Picks.many(testGroups[_group]!, v.tests, (x) => _edit((v) => toggleIn(v.tests, x))),
          if (v.tests.isNotEmpty) ...[
            const SubHeading('Selected. Tap one to remove it.'),
            Picks.many([...v.tests], v.tests, (x) => _edit((v) => toggleIn(v.tests, x))),
          ],
          const SubHeading('Results'),
          const Text('Type what the report says, with units. Leave out names. The assistant uses it for the diagnosis.',
              style: TextStyle(color: muted, fontSize: 15)),
          for (final x in testsToReport(v, app.history(v.patientId).where((y) => y.id != v.id)))
            Row(key: ValueKey('result $x'), crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                  child: Field(v.tests.contains(x) ? 'Result: $x' : 'Result: $x (not ordered today)',
                      value: v.results[x] ?? '', hint: 'Not back yet', onChanged: (r) => _edit((v) => v.results[x] = r))),
              if (v.results.containsKey(x))
                TextButton(
                    onPressed: () => _edit((v) => v.results.remove(x)),
                    child: Text('Remove', semanticsLabel: 'Remove result: $x', style: const TextStyle(color: red))),
            ]),
          Row(crossAxisAlignment: CrossAxisAlignment.end, spacing: 8, children: [
            Expanded(
                child: Field('Another test the patient has a report for',
                    value: _report, onChanged: (x) => setState(() => _report = x))),
            OutlinedButton(
                onPressed: _report.trim().isEmpty
                    ? null
                    : () {
                        final x = _report.trim();
                        _report = '';
                        _edit((v) => v.results.putIfAbsent(x, () => ''));
                      },
                child: const Text('Add')),
          ]),
        ]),
      ],
      right: [
        Panel(title: 'Prescription', children: [
          if (!child) ...[
            RxSuggest(visit: v, patient: p),
            const SubHeading('Add from your templates'),
            Picks(children: [
              for (final t in templates)
                OutlinedButton(
                    onPressed: () {
                      final r = _tracked(() => app.applyTemplate(v, t));
                      _stopped = [for (final x in t.rx) if (stopFor(x.medicine, p, v.date) != null) x.copy()];
                      setState(() => _message = r.added.isEmpty && r.blocked.isEmpty
                          ? (added: ['Everything in ${t.name} is already on the visit.'], blocked: [])
                          : (
                              added: [if (r.added.isNotEmpty) '${t.name} added: ${r.added.join(', ')}.'],
                              blocked: r.blocked
                            ));
                    },
                    child: Text(t.name)),
            ]),
          ],
          Field('Find a medicine by salt or brand', value: _query, onChanged: (x) => setState(() => _query = x)),
          if (_query.trim().isNotEmpty && results.isEmpty && generics.isEmpty)
            const Text('No match in your medicine list. Add it below.', style: TextStyle(color: muted)),
          if (everyday != null && (results.isNotEmpty || generics.isNotEmpty))
            Text('Showing names linked to "$everyday". This only helps you find a name. You decide what suits the patient.',
                style: const TextStyle(color: muted, fontSize: 15)),
          for (final m in results)
            Material(
              type: MaterialType.transparency,
              child: ListTile(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8), side: const BorderSide(color: line)),
                title: Text(m.salt, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(m.brands.isEmpty ? 'Generic only' : m.brands.join(', ')),
                  RegLine(m, age: p.ageAt(v.date)),
                ]),
                isThreeLine: regAlert(m, age: p.ageAt(v.date)) != null,
                trailing: switch (allergyClash(m, p)) {
                  _ when v.rx.any((r) => r.medicine.salt.toLowerCase() == m.salt.toLowerCase()) => TextButton(
                      onPressed: () => _removeSalt(m.salt),
                      child: Text('Remove', semanticsLabel: 'Remove ${m.salt}', style: const TextStyle(color: red))),
                  final a? => Text('Allergy: $a', style: const TextStyle(color: red, fontWeight: FontWeight.w600)),
                  null when regAlert(m, age: p.ageAt(v.date))?.blocks ?? false => const SizedBox(),
                  null => const Text('Add', style: TextStyle(color: blue, fontWeight: FontWeight.w600)),
                },
                onTap: () => _add(m, child: child),
              ),
            ),
          if (generics.isNotEmpty) ...[
            const SubHeading('Not in your list yet'),
            Text(
                app.extraNames.isEmpty
                    ? 'Names from the government Jan Aushadhi list. Tap one to set its dose and add it.'
                    : 'Names from two government lists: Jan Aushadhi, and Common Drug Codes for India (C-DAC). Tap one to set its dose and add it.',
                style: const TextStyle(color: muted, fontSize: 15)),
            for (final g in generics.take(8))
              Material(
                type: MaterialType.transparency,
                child: ListTile(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8), side: const BorderSide(color: line)),
                  title: Text(g),
                  subtitle: regAlert(named(g), age: p.ageAt(v.date)) == null
                      ? null
                      : RegLine(named(g), age: p.ageAt(v.date)),
                  trailing: regAlert(named(g), age: p.ageAt(v.date))?.blocks ?? false
                      ? null
                      : const Text('Set dose', style: TextStyle(color: blue, fontWeight: FontWeight.w600)),
                  // A banned one goes straight to the check, which says why it is not added.
                  onTap: () => regAlert(named(g), age: p.ageAt(v.date))?.blocks ?? false
                      ? _add(named(g), child: child)
                      : _addNew(g, child: child),
                ),
              ),
            if (generics.length > 8)
              Text('${generics.length - 8} more. Type more of the name or the strength to narrow it down.',
                  style: const TextStyle(color: muted, fontSize: 15)),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
                onPressed: () => _addNew(typed, child: child),
                child: Text(typed.isEmpty ? 'Add a new medicine' : 'Add "$typed" as a new medicine')),
          ),
          for (final b in _message?.blocked ?? const <String>[]) Notice(b, tone: Tone.bad),
          for (final r in _stopped)
            if (!v.rx.any((x) => x.medicine.salt.toLowerCase() == r.medicine.salt.toLowerCase()))
              OutlinedButton(onPressed: () => _override(r), child: Text('Prescribe ${r.medicine.salt} anyway')),
          if (_message != null && _message!.added.isNotEmpty)
            Notice(
                _message!.added.length == 1 && _message!.added.first.endsWith('.')
                    ? _message!.added.first
                    : 'Added: ${_message!.added.join(', ')}.',
                tone: Tone.good,
                action: _undo == null
                    ? null
                    : TextButton(
                        onPressed: _undo, child: const Text('Remove what was added', style: TextStyle(color: red)))),
          if (v.rx.isEmpty) const Text('No medicines yet.', style: TextStyle(color: muted)),
          for (final (i, r) in v.rx.indexed)
            _RxCard(
              key: ValueKey(r.medicine.id),
              item: r,
              patient: p,
              age: p.ageAt(v.date),
              day: v.date,
              checks: [for (final c in checks) if (c.salts.contains(r.medicine.salt)) c],
              kept: v.checksKept,
              onKeep: (id) => _edit((v) => toggleIn(v.checksKept, id)),
              onOverride: () => _override(r),
              child: child,
              onEdit: (f) => _edit((v) => f(v.rx[i])),
              onRemove: () {
                _message = _undo = null;
                _edit((v) => v.rx.removeAt(i));
              },
            ),
        ]),
        Panel(title: 'Diet', children: [
          Picks.many(dietText.keys, v.diets, (x) => _edit((v) => toggleIn(v.diets, x))),
          for (final d in v.diets)
            if (adviceText(v.texts, 'diet', d) case final t?) _TwoLines(t, hindi: p.language == 'Hindi'),
          Field('Other diet advice', value: v.dietNote, onChanged: (x) => _edit((v) => v.dietNote = x)),
        ]),
        Panel(title: 'Exercise and yoga', children: [
          Picks.many(moveText.keys, v.moves, (x) => _edit((v) => toggleIn(v.moves, x))),
          for (final d in v.moves) ...[
            if (adviceText(v.texts, 'move', d) case final t?) _TwoLines(t, hindi: p.language == 'Hindi'),
            if (moveVideos[d] case (final id, final by)?)
              Text('Video on the prescription: youtu.be/$id ($by, in English)', style: const TextStyle(fontSize: 15, color: muted)),
          ],
          if (v.moves.any((x) => x != 'Rest') || v.moveNote.trim().isNotEmpty)
            const Text(
                'A line also prints telling the patient when to stop. Check first for heart disease, pregnancy or a recent operation.',
                style: TextStyle(fontSize: 15, color: muted)),
          Field('Other exercise advice', value: v.moveNote, onChanged: (x) => _edit((v) => v.moveNote = x)),
        ]),
        PaperPanel(visit: v, patient: p, onEdit: _edit),
        Panel(children: [
          Field('Advice for the patient', value: v.advice, lines: 2, onChanged: (x) => _edit((v) => v.advice = x)),
          const SubHeading('Follow-up after'),
          Picks(children: [
            for (final (label, days) in const [('2 days', 2), ('5 days', 5), ('1 week', 7), ('1 month', 30)])
              Pick(label,
                  on: v.followDays == days,
                  onTap: () => _edit((v) => v.followDays = v.followDays == days ? 0 : days)),
          ]),
          Field('Or after how many days',
              value: v.followDays == 0 ? '' : '${v.followDays}',
              keyboard: TextInputType.number,
              maxLength: 3,
              onChanged: (x) => _edit((v) => v.followDays = int.tryParse(x.trim())?.clamp(0, 365) ?? 0)),
          const SubHeading('To check at that visit'),
          Picks.many({
            for (final x in const ['BP', 'Blood sugar', 'Weight', 'Fever', 'Side effects of the medicines']) x,
            for (final x in testsToReport(v, app.history(v.patientId).where((y) => y.id != v.id)))
              if (!v.reported.containsKey(x)) '$x result',
            ...v.followChecks,
          }, v.followChecks, (x) => _edit((v) => toggleIn(v.followChecks, x))),
          Field('Anything else to check', value: v.followNote, onChanged: (x) => _edit((v) => v.followNote = x)),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
                onPressed: () {
                  app.flush(v);
                  push(context, PreviewScreen(v.id));
                },
                child: const Text('Preview prescription')),
          ),
          if (!child) TextButton(onPressed: _saveTemplate, child: const Text('Save this visit as a template')),
          if (v.status != VisitStatus.done)
            TextButton(
                onPressed: () async {
                  final nav = Navigator.of(context);
                  if (!await confirmRemove(context, 'Remove this visit?',
                      'Everything entered in it is deleted and cannot be brought back. Finished visits are not affected.',
                      yes: 'Remove')) {
                    return;
                  }
                  nav.pop();
                  await app.removeVisit(v.id);
                },
                child: const Text('Remove this visit', style: TextStyle(color: red))),
        ]),
      ],
    );
  }
}

/// The India drug regulatory alert under a medicine in a list, or nothing.
class RegLine extends StatelessWidget {
  final Medicine medicine;
  final int? age;
  const RegLine(this.medicine, {super.key, this.age});
  @override
  Widget build(BuildContext context) => switch (regAlert(medicine, age: age)) {
        final a? => Text(a.text, style: TextStyle(color: a.blocks ? red : amber, fontSize: 15, fontWeight: FontWeight.w600)),
        null => const SizedBox(),
      };
}

class _TwoLines extends StatelessWidget {
  final (String, String) text;
  final bool hindi;
  const _TwoLines(this.text, {required this.hindi});
  @override
  Widget build(BuildContext context) => Text(hindi ? '${text.$1}\n${text.$2}' : text.$1);
}

class _RxCard extends StatelessWidget {
  final RxItem item;
  final Patient patient;
  final int age;
  final DateTime day;

  /// Warnings about the whole prescription that involve this medicine, and those the doctor kept.
  final List<RxCheck> checks;
  final List<String> kept;
  final void Function(String id) onKeep;
  final VoidCallback onOverride;
  final bool child;
  final void Function(void Function(RxItem r)) onEdit;
  final VoidCallback onRemove;
  const _RxCard(
      {super.key,
      required this.item,
      required this.patient,
      required this.age,
      required this.day,
      required this.checks,
      required this.kept,
      required this.onKeep,
      required this.onOverride,
      required this.child,
      required this.onEdit,
      required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final r = item, m = r.medicine;
    final clash = allergyClash(m, patient), alerts = regAlerts(m, age: age);
    final check = checkSummary(m, patient), stop = stopFor(m, patient, day), over = overridden(r, patient, day);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          border: Border.all(color: clash == null && !alerts.any((a) => a.blocks) ? const Color(0xFFC3CED9) : red),
          borderRadius: BorderRadius.circular(10)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10, children: [
        Row(children: [
          Expanded(
              child: Text(m.salt.toUpperCase(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
          TextButton(
              onPressed: onRemove,
              child: Text('Remove', semanticsLabel: 'Remove ${m.salt}', style: const TextStyle(color: red))),
        ]),
        if (stop != null)
          over
              ? Notice('$stop\nYou prescribe it anyway: ${r.overrideWhy}',
                  tone: Tone.warn,
                  action: TextButton(onPressed: () => onEdit((r) => r.overrideWhy = ''), child: const Text('Undo')))
              : Notice('$stop Remove it, or prescribe it anyway and write why.',
                  tone: Tone.bad, action: OutlinedButton(onPressed: onOverride, child: const Text('Prescribe anyway'))),
        if (clash == null)
          Text(check.text, style: TextStyle(fontSize: 15, color: check.warn ? amber : muted)),
        for (final a in alerts)
          if (!a.blocks) Notice('India drug regulatory alert. ${a.text}', tone: Tone.warn),
        for (final c in checks)
          if (!c.decide)
            Notice(c.text, tone: Tone.warn)
          else if (kept.contains(c.id))
            Notice('You chose to keep this: ${c.text}',
                tone: Tone.warn, action: TextButton(onPressed: () => onKeep(c.id), child: const Text('Undo')))
          else
            Notice('${c.text} Change it, or keep it if you have a reason.',
                tone: Tone.bad, action: OutlinedButton(onPressed: () => onKeep(c.id), child: const Text('Keep it'))),
        Picks(children: [
          Pick('Generic', note: 'Any brand', on: r.brand.isEmpty, onTap: () => onEdit((r) => r.brand = '')),
          for (final b in m.brands)
            Pick(b, note: 'Your list', on: r.brand == b, onTap: () => onEdit((r) => r.brand = b)),
        ]),
        GuideView(m, patient: patient, day: day),
        DoseEditor(r, adult: !child, hindi: patient.language == 'Hindi', onEdit: onEdit),
        Field('What it is for. This prints under the medicine.',
            value: r.reason, onChanged: (x) => onEdit((r) => r.reason = x)),
      ]),
    );
  }
}

class _OverrideDialog extends StatefulWidget {
  final String salt, stop;
  const _OverrideDialog(this.salt, this.stop);
  @override
  State<_OverrideDialog> createState() => _OverrideDialogState();
}

class _OverrideDialogState extends State<_OverrideDialog> {
  var _why = '';
  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Prescribe ${widget.salt} anyway?'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, spacing: 12, children: [
            Notice(widget.stop, tone: Tone.bad),
            const Text('This is your decision. Your reason is saved with the visit and printed under the medicine, so the '
                'chemist and other doctors know it was not missed. A chemist may still refuse to supply it.'),
            Field('Why this patient needs it', value: _why, lines: 2, onChanged: (x) => setState(() => _why = x)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: red),
              onPressed: _why.trim().isEmpty ? null : () => Navigator.pop(context, _why.trim()),
              child: const Text('Prescribe anyway')),
        ],
      );
}

class _NameDialog extends StatefulWidget {
  const _NameDialog();
  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  var _name = '';
  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Save as template'),
        content: Column(mainAxisSize: MainAxisSize.min, spacing: 12, children: [
          const Text('Saves the medicines, tests, diet, exercise and advice. Nothing about the patient is kept, '
              'so check that the advice does not name them.'),
          Field('Template name', value: _name, onChanged: (x) => _name = x),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, _name), child: const Text('Save template')),
        ],
      );
}
