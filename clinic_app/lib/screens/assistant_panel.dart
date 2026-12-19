import 'dart:convert';

import 'package:flutter/material.dart' hide Page;

import '../app_state.dart';
import '../assistant.dart';
import '../claude_assistant.dart';
import '../models.dart';
import '../guide.dart';
import '../references.dart';
import '../regulatory.dart';
import '../rules.dart';
import '../ui.dart';
import 'guide.dart';

const _failed = 'No reply from the assistant right now. Please carry on without it, or try again later.';

/// Stands on everything the assistant returns.
class DraftNotice extends StatelessWidget {
  final String log;
  const DraftNotice(this.log, {super.key});
  @override
  Widget build(BuildContext context) {
    final entry = AppScope.of(context).assistantCall(log)!;
    return Notice(
        entry['practice'] == true
            ? 'Practice reply, made up for testing. It is not medical advice, and nothing was sent anywhere.'
            : 'Draft by Claude AI. It can be wrong, so check it before you use any of it.\nModel: ${callText(entry)}',
        tone: Tone.warn);
  }
}

/// Which model answered, how long it took and how much it used.
String callText(Map<String, dynamic> entry) {
  if (entry['practice'] == true) return 'Practice reply, no model called';
  final call = entry['call'] as Map?, model = call?['model'] as String?;
  if (model == null) return entry['error'] == null ? 'Model not recorded' : 'No model called';
  final tokens = ((call!['tokensIn'] ?? 0) as int) + ((call['tokensOut'] ?? 0) as int);
  return [modelName(model), '${call['seconds']} s', if (tokens > 0) '$tokens tokens'].join(' · ');
}

/// The list of model calls, in Settings.
class AssistantCalls extends StatefulWidget {
  const AssistantCalls({super.key});
  @override
  State<AssistantCalls> createState() => _AssistantCallsState();
}

class _AssistantCallsState extends State<AssistantCalls> {
  static const _tasks = {'diagnosis': 'Suggestions', 'prescription': 'Medicines', 'paper': 'Prescription text', 'ask': 'Question', 'notes': 'Reading notes', 'summary': 'Summary'};
  var _show = 5;

  @override
  Widget build(BuildContext context) {
    final calls = AppScope.of(context).assistantCalls;
    return Panel(title: 'Model calls', children: [
      if (calls.isEmpty) const Text('The assistant has not been asked yet.', style: TextStyle(color: muted)),
      for (final c in calls.take(_show))
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: line))),
          padding: const EdgeInsets.only(top: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(callText(c), style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(
                '${_tasks[c['task']]} · ${dateText(DateTime.parse(c['on']))}, ${timeText(DateTime.parse(c['on']))}',
                style: const TextStyle(fontSize: 15, color: muted)),
            if (c['error'] != null) Text('Failed: ${c['error']}', style: const TextStyle(fontSize: 15, color: red)),
          ]),
        ),
      if (calls.length > _show)
        TextButton(onPressed: () => setState(() => _show += 20), child: const Text('Show more')),
    ]);
  }
}

/// Shows the doctor exactly what a request contains.
class SentView extends StatelessWidget {
  final Map<String, dynamic> sent;
  const SentView(this.sent, {super.key});
  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: () => showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('What the assistant is given'),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
                  Text("The patient's name and phone number are left out. Do not type other names in the notes, "
                      'because the app may not recognise them. '
                      '${AppScope.read(context).assistant.practice ? 'In practice mode, nothing is sent anywhere.' : 'This is sent to Anthropic, the company that makes Claude.'}'),
                  SelectableText(const JsonEncoder.withIndent('  ').convert(sent),
                      style: const TextStyle(fontSize: 14, color: muted)),
                ]),
              ),
            ),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
          ),
        ),
        child: const Text('See what it is given'),
      );
}

/// One suggestion with its reason and a button.
class _Idea extends StatelessWidget {
  final String title, why, action, done;
  final String? tag, problem;
  final bool taken;
  final VoidCallback onTake, onRemove;
  final List<Source> pages;
  const _Idea(this.title, this.why,
      {this.tag,
      this.problem,
      this.action = 'Add',
      this.done = 'Added',
      this.pages = const [],
      required this.taken,
      required this.onTake,
      required this.onRemove});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: problem == null ? line : red),
            borderRadius: BorderRadius.circular(8)),
        child: Row(spacing: 8, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
              Text(tag == null ? title : '$title · $tag', style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(why, style: const TextStyle(fontSize: 15, color: muted)),
              if (pages.isNotEmpty) RefLinks(pages),
              if (problem != null) Text(problem!, style: const TextStyle(color: red, fontWeight: FontWeight.w600)),
            ]),
          ),
          if (taken)
            Column(children: [
              Text(done, style: const TextStyle(color: green, fontWeight: FontWeight.w600)),
              TextButton(
                  onPressed: onRemove,
                  child: Text('Remove', semanticsLabel: 'Remove $title', style: const TextStyle(color: red))),
            ])
          else if (problem == null)
            TextButton(onPressed: onTake, child: Text(action, semanticsLabel: '$action $title')),
        ]),
      );
}

/// One question with its likely answers. The doctor taps one or writes another.
class _Ask extends StatelessWidget {
  final Question q;
  final String answer;
  final ValueChanged<String> onAnswer;
  const _Ask(this.q, {super.key, required this.answer, required this.onAnswer});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: answer.trim().isEmpty ? line : green),
            borderRadius: BorderRadius.circular(8)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8, children: [
          Text('${q.kind}: ${q.question}', style: const TextStyle(fontWeight: FontWeight.w700)),
          if (q.separates.isNotEmpty)
            Text('Tells apart: ${q.separates}', style: const TextStyle(fontSize: 15, color: muted)),
          Picks(children: [
            for (final o in q.options) Pick(o, on: answer == o, onTap: () => onAnswer(answer == o ? '' : o)),
          ]),
          Field('Or write what you found', value: answer, onChanged: onAnswer),
        ]),
      );
}

/// The way to a diagnosis: ask, weigh up, prove with tests, then treat. It runs only when the doctor taps the button.
class SuggestPanel extends StatefulWidget {
  final Visit visit;
  final Patient patient;
  final void Function(void Function(Visit v)) onEdit;
  const SuggestPanel({super.key, required this.visit, required this.patient, required this.onEdit});
  @override
  State<SuggestPanel> createState() => _SuggestPanelState();
}

class _SuggestPanelState extends State<SuggestPanel> {
  Suggestions? _reply;
  Map<String, dynamic>? _sent;
  String? _log, _problem;
  var _busy = false;

  Map<String, dynamic> get _input {
    final v = widget.visit;
    final app = AppScope.read(context);
    return visitInput(v, widget.patient, app.history(v.patientId).where((x) => x.id != v.id),
        medicines: app.medicines.values.toList()..sort((a, b) => a.salt.compareTo(b.salt)));
  }

  /// What the reply rests on. Ordering a suggested test does not make it out of date; its result does.
  static String _basis(Map<String, dynamic> input) =>
      jsonEncode({...input}..removeWhere((k, _) => k == 'testsWaiting' || k == 'appLists'));

  Future<void> _ask() async {
    final sent = _input;
    setState(() {
      _busy = true;
      _problem = _reply = null;
    });
    try {
      final (reply, log) =
          await AppScope.read(context).askAssistant(AssistantTask.diagnosis, sent, Suggestions.fromJson);
      if (!mounted) return;
      _reply = reply;
      _log = log;
      _sent = sent;
    } catch (e) {
      debugPrint('Assistant failed: ${e.runtimeType}');
      _problem = e is AssistantProblem ? e.message : _failed;
    }
    if (mounted) setState(() => _busy = false);
  }

  void _take(String what, void Function(Visit v) change) {
    widget.onEdit(change);
    AppScope.read(context).noteTaken(_log!, what);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final v = widget.visit, p = widget.patient, r = _reply, age = p.ageAt(v.date);
    final enough = v.complaints.isNotEmpty || v.note.trim().isNotEmpty;
    final changed = r != null && _basis(_sent!) != _basis(_input);
    final empty = r != null && r.diagnoses.isEmpty && r.redFlags.isEmpty;
    final past = app.history(v.patientId).where((x) => x.id != v.id).toList();
    final waiting = [for (final t in testsToReport(v, past)) if (!v.reported.containsKey(t)) t];
    // A result must be on record before anything is shown as proved.
    final proof = v.reported.isNotEmpty || v.note.trim().isNotEmpty || past.any((x) => x.reported.isNotEmpty);
    final answered = {...v.answered}..removeWhere((k, _) => r != null && r.ask.any((q) => q.question == k));
    Widget update() => Align(
        alignment: Alignment.centerLeft,
        child: FilledButton(onPressed: _busy || !changed ? null : _ask, child: const Text('Update diagnosis')));
    return Panel(title: 'Assistant', children: [
      Picks(children: [
        FilledButton(
            onPressed: _busy || !enough ? null : _ask,
            child: Text(_busy
                ? 'Thinking…'
                : r == null
                    ? 'Suggest diagnosis'
                    : 'Ask again')),
        if (r != null) TextButton(onPressed: () => setState(() => _reply = null), child: const Text('Close')),
        if (enough) SentView(_input),
      ]),
      if (enough && r == null)
        const Text('It asks questions, weighs up the diagnosis with your answers, then names the tests that prove it.',
            style: TextStyle(color: muted)),
      if (answered.isNotEmpty) ...[
        const SubHeading('Answered so far'),
        for (final e in answered.entries)
          Row(children: [
            Expanded(child: Text('${e.key} ${e.value}')),
            TextButton(
                onPressed: () => widget.onEdit((v) => v.answers.remove(e.key)),
                child: Text('Remove', semanticsLabel: 'Remove answer: ${e.key}', style: const TextStyle(color: red))),
          ]),
      ],
      if (!enough) const Text('Enter a complaint or a note first.', style: TextStyle(color: muted)),
      if (_problem != null) Notice(_problem!, tone: Tone.bad),
      if (r != null) ...[
        DraftNotice(_log!),
        if (changed)
          const Notice('The visit has changed since this reply. Update the diagnosis to include the change.', tone: Tone.warn),
        for (final x in r.redFlags) Notice('Red flag: $x', tone: Tone.bad),
        if (!empty && p.sex == 'Female' && age >= 12 && age <= 55)
          const Notice('Pregnancy is not recorded in this app. Ask before choosing medicines or an X-ray.',
              tone: Tone.warn),
        if (r.next.isNotEmpty) Notice('Do next: ${r.next}', tone: Tone.info),
        if (r.ask.isNotEmpty) ...[
          const SubHeading('1. Ask and examine'),
          for (final q in r.ask)
            _Ask(q,
                key: ValueKey(q.question),
                answer: v.answers[q.question] ?? '',
                onAnswer: (x) =>
                    widget.onEdit((v) => x.isEmpty ? v.answers.remove(q.question) : v.answers[q.question] = x)),
          update(),
        ],
        if (r.diagnoses.isNotEmpty) const SubHeading('2. Diagnosis so far'),
        for (final d in r.diagnoses)
          _Idea(
              d.name,
              [
                if (d.supports.isNotEmpty) 'For: ${d.supports}',
                if (d.against.isNotEmpty) 'Against or missing: ${d.against}',
              ].join('\n'),
              tag: proof && d.certainty.startsWith('Confirmed')
                  ? d.certainty
                  : '${d.rank} · ${proof ? d.certainty : 'Clinical only'}',
              action: 'Use',
              done: 'In use',
              pages: referencesFor(d.name),
              taken: v.diagnosis == d.name,
              onRemove: () => _take('removed diagnosis: ${d.name}', (v) => v.diagnosis = ''),
              onTake: () => _take('diagnosis: ${d.name}', (v) => v.diagnosis = d.name)),
        if (r.ruledOut.isNotEmpty) ...[
          const SubHeading('Now unlikely'),
          for (final x in r.ruledOut) Text('• ${x.name}: ${x.why}'),
        ],
        if (r.tests.isNotEmpty || waiting.isNotEmpty) const SubHeading('3. Prove it with tests'),
        for (final (deeper, label) in const [(false, 'First tests'), (true, 'Deeper tests, to find the cause itself')])
          if (r.tests.any((t) => t.deeper == deeper)) ...[
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: muted)),
            for (final t in r.tests.where((t) => t.deeper == deeper))
              _Idea(t.name, t.meaning,
                  tag: t.confirms.isEmpty ? null : 'for ${t.confirms}',
                  taken: v.tests.contains(t.name),
                  onRemove: () => _take('removed test: ${t.name}', (v) {
                        v.tests.remove(t.name);
                        if ((v.results[t.name] ?? '').trim().isEmpty) v.results.remove(t.name);
                      }),
                  onTake: () => _take('test: ${t.name}', (v) => v.tests.add(t.name))),
          ],
        if (waiting.isNotEmpty) ...[
          Text('Waiting for: ${waiting.join(', ')}. Enter each result under Tests, then update the diagnosis. '
              'If the report comes another day, enter it at the next visit.'),
          if (r.ask.isEmpty) update(),
        ] else if (r.ask.isEmpty && changed)
          update(),
        if (!empty) ...[
          const SubHeading('4. Treat'),
          Text(p.isChildAt(v.date)
              ? 'Medicine suggestions are off for patients under 18. Write the treatment yourself.'
              : 'Set the diagnosis, then tap "Suggest medicines" under Prescription. It uses your answers and the test results.'),
        ],
        Text(
            [
              r.basis,
              if (!empty && !app.assistant.practice) 'This comes from the general knowledge of the AI, which did not look up any page. Use the references to check it.',
              if (!empty) 'Suggestions only. You decide the diagnosis and the treatment.',
            ].join(' '),
            style: const TextStyle(color: muted)),
      ],
    ]);
  }
}

/// A suggested medicine. The app's own allergy check runs on it, whatever the assistant says.
class _SaltIdea extends StatelessWidget {
  final SaltIdea idea;
  final Visit visit;
  final Patient patient;
  final String log;
  const _SaltIdea(this.idea, {required this.visit, required this.patient, required this.log});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), s = idea;
    final found = findSalt(s.salt, app.medicines.values), mine = found.exact;
    final item = ideaItem(s, mine);
    final clash = allergyClash(item.medicine, patient), alert = regAlert(item.medicine, age: patient.ageAt(visit.date));
    final why = [
      s.why,
      if (mine == null)
        found.other.isEmpty
            ? 'It is not in your medicine list. Add it in Settings, or add the salt only and write the dose yourself.'
            : 'Your list has only ${found.other.map((m) => m.salt).join(', ')}. This adds the salt only, and you write the dose.',
      if (alert != null && !alert.blocks) alert.text,
      if (clash == null) checkSummary(item.medicine, patient).text,
    ].join(' ');
    final guide = guidesFor(item.medicine), single = guide.length == 1 && guideIsWhole(item.medicine);
    final teach = [
      if (single) ...[
        'Benefit: ${guide.single.benefit}',
        'Trade-off: ${guide.single.tradeOff}',
        for (final d in guide.single.doses) 'Reference dose, ${d.use}: ${d.dose}',
      ] else ...[
        if (s.benefit.isNotEmpty) 'Benefit: ${s.benefit}',
        if (s.tradeOff.isNotEmpty) 'Trade-off: ${s.tradeOff}',
      ],
      if (s.usualDose.isNotEmpty) 'Dose for this patient, from the AI and not a reference: ${s.usualDose}',
    ];
    bool same(RxItem r) => r.medicine.salt.toLowerCase() == item.medicine.salt.toLowerCase();
    return _Idea(s.salt, [why, ...teach].join('\n'),
        pages: single ? guide.single.sources : const [],
        onRemove: () {
          app.edit(visit, (v) => v.rx.removeWhere(same));
          app.noteTaken(log, 'removed medicine: ${s.salt}');
        },
        tag: mine == null || item.dose.isEmpty ? null : '${item.dose}${item.days > 0 ? ', ${item.days} days' : ''}',
        problem: clash != null
            ? 'Blocked: allergy to $clash.'
            : alert != null && alert.blocks
                ? 'Blocked. ${alert.text}'
                : null,
        action: mine == null ? 'Add salt only' : 'Add',
        taken: visit.rx.any(same),
        onTake: () {
      if (app.addItems(visit, [item]).added.isNotEmpty) app.noteTaken(log, 'medicine: ${s.salt}');
    });
  }
}

/// Medicines to consider, in the Prescription panel. It runs only when the doctor taps the button.
class RxSuggest extends StatefulWidget {
  final Visit visit;
  final Patient patient;
  const RxSuggest({super.key, required this.visit, required this.patient});
  @override
  State<RxSuggest> createState() => _RxSuggestState();
}

class _RxSuggestState extends State<RxSuggest> {
  RxIdeas? _reply;
  String? _log, _problem, _sent;
  var _busy = false;

  Map<String, dynamic> get _input {
    final v = widget.visit, app = AppScope.read(context);
    return prescriptionInput(v, widget.patient, app.history(v.patientId).where((x) => x.id != v.id),
        medicines: app.medicines.values.toList()..sort((a, b) => a.salt.compareTo(b.salt)));
  }

  /// What a suggestion rests on. Adding a suggested medicine does not make the others out of date.
  static String _basis(Map<String, dynamic> input) =>
      jsonEncode({...input}..removeWhere((k, _) => k == 'prescribed' || k == 'testsWaiting' || k == 'appLists'));

  Future<void> _ask() async {
    final sent = _input;
    setState(() {
      _busy = true;
      _problem = _reply = null;
    });
    try {
      final (reply, log) =
          await AppScope.read(context).askAssistant(AssistantTask.prescription, sent, RxIdeas.fromJson);
      if (!mounted) return;
      _reply = reply;
      _log = log;
      _sent = _basis(sent);
    } catch (e) {
      debugPrint('Assistant failed: ${e.runtimeType}');
      _problem = e is AssistantProblem ? e.message : _failed;
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), v = widget.visit, p = widget.patient, r = _reply, age = p.ageAt(v.date);
    final waiting = [
      for (final t in testsToReport(v, app.history(v.patientId).where((x) => x.id != v.id)))
        if (!v.reported.containsKey(t)) t,
    ];
    final enough = v.complaints.isNotEmpty || v.note.trim().isNotEmpty || v.diagnosis.trim().isNotEmpty;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
      Picks(children: [
        FilledButton(
            onPressed: _busy || !enough ? null : _ask,
            child: Text(_busy
                ? 'Thinking…'
                : r == null
                    ? 'Suggest medicines'
                    : 'Suggest again')),
        if (r != null) TextButton(onPressed: () => setState(() => _reply = null), child: const Text('Close')),
        if (enough) SentView(_input),
      ]),
      Text(
          enough
              ? 'Uses the complaint, ${v.diagnosis.trim().isEmpty ? '' : 'your diagnosis, '}answers, test results, past illnesses, regular medicines and allergies.'
              : 'Enter a complaint or a diagnosis to get medicine suggestions.',
          style: const TextStyle(color: muted)),
      if (_problem != null) Notice(_problem!, tone: Tone.bad),
      if (r != null) ...[
        DraftNotice(_log!),
        if (_sent != _basis(_input))
          const Notice('The visit has changed since this reply. Suggest again to include the change.', tone: Tone.warn),
        if (v.diagnosis.trim().isEmpty)
          const Notice('You have not set a diagnosis, so these rest on the complaint alone.', tone: Tone.warn),
        if (p.sex == 'Female' && age >= 12 && age <= 55)
          const Notice('Pregnancy is not recorded in this app. Ask before choosing medicines.', tone: Tone.warn),
        if (waiting.isNotEmpty)
          Notice('No result yet for ${waiting.join(', ')}. The diagnosis may change when it comes.', tone: Tone.warn),
        for (final x in r.cautions) Notice(x, tone: Tone.warn),
        if (r.salts.isEmpty) const Text('No medicine was suggested.') else const SubHeading('Medicines to consider'),
        for (final s in r.salts) _SaltIdea(s, visit: v, patient: p, log: _log!),
        if (r.diets.isNotEmpty || r.moves.isNotEmpty) const SubHeading('Diet and exercise'),
        for (final (kind, names, mine) in [('diet', r.diets, v.diets), ('exercise', r.moves, v.moves)])
          for (final x in names)
            _Idea(kind == 'diet' ? '$x diet' : x, 'Your ready advice.', taken: mine.contains(x), onRemove: () {
              app.edit(v, (_) => mine.remove(x));
              app.noteTaken(_log!, 'removed $kind: $x');
            }, onTake: () {
              app.edit(v, (_) => mine.add(x));
              app.noteTaken(_log!, '$kind: $x');
            }),
        if (r.avoid.isNotEmpty) ...[
          const SubHeading('Avoid for this patient'),
          for (final x in r.avoid) Text('• ${x.name}: ${x.why}'),
        ],
        if (r.ask.isNotEmpty) ...[
          const SubHeading('Ask before prescribing'),
          Text(r.ask.map((x) => '• $x').join('\n')),
        ],
        Text('${r.basis} Suggestions only. You choose each medicine and its dose.', style: const TextStyle(color: muted)),
        const Divider(),
      ],
    ]);
  }
}

/// The clinical summary on the paper, and a draft of everything that backs up the treatment.
class PaperPanel extends StatefulWidget {
  final Visit visit;
  final Patient patient;
  final void Function(void Function(Visit v)) onEdit;
  const PaperPanel({super.key, required this.visit, required this.patient, required this.onEdit});
  @override
  State<PaperPanel> createState() => _PaperPanelState();
}

class _PaperPanelState extends State<PaperPanel> {
  PaperDraft? _reply;
  String? _log, _problem, _sent;
  var _busy = false;

  Map<String, dynamic> get _input {
    final v = widget.visit;
    return paperInput(v, widget.patient, AppScope.read(context).history(v.patientId).where((x) => x.id != v.id));
  }

  static String _basis(Map<String, dynamic> input) => jsonEncode({...input}..remove('suspected'));

  Future<void> _ask() async {
    final sent = _input;
    setState(() {
      _busy = true;
      _problem = _reply = null;
    });
    try {
      final (reply, log) = await AppScope.read(context).askAssistant(AssistantTask.paper, sent, PaperDraft.fromJson);
      if (!mounted) return;
      _reply = reply;
      _log = log;
      _sent = _basis(sent);
    } catch (e) {
      debugPrint('Assistant failed: ${e.runtimeType}');
      _problem = e is AssistantProblem ? e.message : _failed;
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    final v = widget.visit, r = _reply, enough = v.diagnosis.trim().isNotEmpty || v.suspected.trim().isNotEmpty;
    void change(String what, void Function(Visit v) f) {
      widget.onEdit(f);
      AppScope.read(context).noteTaken(_log!, what);
    }

    Widget part(String title, String text, bool taken, void Function(Visit v) use, void Function(Visit v) remove) =>
        _Idea(title, text,
            action: 'Use',
            done: 'In use',
            taken: taken,
            onTake: () => change(title.toLowerCase(), use),
            onRemove: () => change('removed ${title.toLowerCase()}', remove));
    return Panel(title: 'Clinical summary, for the printed prescription', children: [
      Picks(children: [
        OutlinedButton(
            onPressed: _busy || !enough ? null : _ask,
            child: Text(_busy
                ? 'Writing…'
                : r == null
                    ? 'Draft from this visit'
                    : 'Draft again')),
        if (r != null) TextButton(onPressed: () => setState(() => _reply = null), child: const Text('Close draft')),
        if (enough) SentView(_input),
      ]),
      Text(
          enough
              ? 'Best done last. It turns your questions, findings and results into a short summary, says what each medicine is for, and checks that they support each other.'
              : 'Set a diagnosis, or what you suspect, before you ask for a draft.',
          style: const TextStyle(color: muted)),
      if (_problem != null) Notice(_problem!, tone: Tone.bad),
      if (r != null) ...[
        DraftNotice(_log!),
        if (_sent != _basis(_input))
          const Notice('The visit has changed since this draft. Draft again to include the change.', tone: Tone.warn),
        for (final x in r.gaps) Notice('Not supported, or missing: $x', tone: Tone.warn),
        if (r.summary.isNotEmpty)
          part('Clinical summary', r.summary, v.summary == r.summary, (v) => v.summary = r.summary, (v) => v.summary = ''),
        if (r.suspected.isNotEmpty)
          part('Suspected', r.suspected, v.suspected == r.suspected, (v) => v.suspected = r.suspected,
              (v) => v.suspected = ''),
        // Only with a report on record, whatever the assistant says.
        if (r.proof.isNotEmpty &&
            v.diagnosis.trim().isNotEmpty &&
            [v, ...AppScope.read(context).history(v.patientId)].any((x) => x.reported.isNotEmpty))
          part('Diagnosis confirmed by', r.proof, v.proved && v.proof == r.proof, (v) {
            v
              ..proof = r.proof
              ..provedFor = v.diagnosis;
          }, (v) => v.proof = v.provedFor = ''),
        for (final x in v.rx)
          if (r.reasons[x.medicine.salt] case final why? when why.isNotEmpty)
            part('${x.medicine.salt} is for', why, x.reason == why, (_) => x.reason = why, (_) => x.reason = ''),
        if (r.followDays > 0 || r.checks.isNotEmpty)
          part(
              'Next visit',
              [
                if (r.followDays > 0) 'After ${r.followDays} days.',
                if (r.checks.isNotEmpty) 'Check: ${r.checks.join('; ')}.',
              ].join(' '),
              (r.followDays == 0 || v.followDays == r.followDays) && r.checks.every(v.followChecks.contains), (v) {
            if (r.followDays > 0) v.followDays = r.followDays;
            v.followChecks.addAll(r.checks.where((x) => !v.followChecks.contains(x)).toList());
          }, (v) {
            if (v.followDays == r.followDays) v.followDays = 0;
            v.followChecks.removeWhere(r.checks.contains);
          }),
      ],
      Field('History, discussion and findings in a few sentences',
          value: v.summary, lines: 5, onChanged: (x) => widget.onEdit((v) => v.summary = x)),
      const Text('The patient and the chemist can read this. Your private notes are not printed.',
          style: TextStyle(color: muted, fontSize: 15)),
    ]);
  }
}

typedef _Found = ({String label, void Function(Visit v) apply});

/// Finds complaints, readings and findings in the doctor's notes, and fills in the ones the doctor keeps.
class NotesHelper extends StatefulWidget {
  final Visit visit;
  final Patient patient;
  final void Function(void Function(Visit v)) onEdit;
  const NotesHelper({super.key, required this.visit, required this.patient, required this.onEdit});
  @override
  State<NotesHelper> createState() => _NotesHelperState();
}

class _NotesHelperState extends State<NotesHelper> {
  List<_Found>? _found;
  final _off = <String>{};
  String? _log, _problem, _readFrom;
  var _busy = false;

  List<_Found> _new(NoteDraft draft) {
    final app = AppScope.read(context), v = widget.visit;
    return [
      for (final c in draft.complaints)
        if (app.tidyComplaint(c.name) case final name
            when name.isNotEmpty &&
                (!v.complaints.contains(name) || (c.duration.isNotEmpty && v.complaintTimes[name] == null)))
          (
            label: c.duration.isEmpty ? name : '$name (${c.duration})',
            apply: (v) {
              if (!v.complaints.contains(name)) v.complaints.add(name);
              if (c.duration.isNotEmpty) v.setComplaintTime(name, c.duration);
            }
          ),
      for (final e in draft.vitals.entries)
        if (v.vital(e.key) != e.value)
          (
            label: '${e.key}: ${e.value}${v.vital(e.key).isEmpty ? '' : ' (now ${v.vital(e.key)})'}',
            apply: (v) => v.vitals[e.key] = e.value
          ),
      for (final x in draft.exam)
        if (!v.exam.contains(x)) (label: x, apply: (v) => v.exam.add(x)),
    ];
  }

  Future<void> _read() async {
    final from = widget.visit.note;
    setState(() {
      _busy = true;
      _problem = _found = null;
    });
    try {
      final (draft, log) = await AppScope.read(context).askAssistant(
          AssistantTask.notes, notesInput(from, widget.patient), NoteDraft.fromJson);
      if (!mounted) return;
      _log = log;
      _readFrom = from;
      _off.clear();
      _found = _new(draft);
    } catch (e) {
      debugPrint('Assistant failed: ${e.runtimeType}');
      _problem = e is AssistantProblem ? e.message : _failed;
    }
    if (mounted) setState(() => _busy = false);
  }

  void _fill(List<_Found> keep) {
    widget.onEdit((v) {
      for (final x in keep) {
        x.apply(v);
      }
    });
    AppScope.read(context).noteTaken(_log!, 'notes: ${keep.map((x) => x.label).join('; ')}');
    setState(() => _found = null);
  }

  @override
  Widget build(BuildContext context) {
    final note = widget.visit.note;
    if (note.trim().isEmpty) return const SizedBox.shrink();
    final found = _readFrom == note ? _found : null; // an old reading goes away when the notes change
    final keep = <_Found>[...?found?.where((x) => !_off.contains(x.label))];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8, children: [
      OutlinedButton(
          onPressed: _busy ? null : _read, child: Text(_busy ? 'Reading…' : 'Fill in the visit from these notes')),
      if (_problem != null) Notice(_problem!, tone: Tone.bad),
      if (found != null) DraftNotice(_log!),
      if (found != null && found.isEmpty)
        const Text('Nothing new was found in the notes.', style: TextStyle(color: muted)),
      if (found != null && found.isNotEmpty) ...[
        const Text('Found in your notes. Tap any that is wrong to leave it out.'),
        Picks(children: [
          for (final x in found)
            Pick(x.label,
                on: !_off.contains(x.label),
                onTap: () => setState(() => _off.contains(x.label) ? _off.remove(x.label) : _off.add(x.label))),
        ]),
        Picks(children: [
          FilledButton(onPressed: keep.isEmpty ? null : () => _fill(keep), child: const Text('Fill these in')),
          TextButton(onPressed: () => setState(() => _found = null), child: const Text('Discard')),
        ]),
      ],
    ]);
  }
}

/// A short summary of the patient's record, drafted by the assistant and corrected by the doctor.
class SummaryPanel extends StatefulWidget {
  final Patient patient;
  const SummaryPanel(this.patient, {super.key});
  @override
  State<SummaryPanel> createState() => _SummaryPanelState();
}

class _SummaryPanelState extends State<SummaryPanel> {
  String? _draft, _log, _problem;
  var _busy = false;

  Map<String, dynamic> get _input =>
      summaryInput(widget.patient, AppScope.read(context).history(widget.patient.id), DateTime.now());

  Future<void> _ask() async {
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      final (text, log) = await AppScope.read(context)
          .askAssistant(AssistantTask.summary, _input, (j) => (j['summary'] as String).trim());
      _draft = text;
      _log = log;
    } catch (e) {
      debugPrint('Assistant failed: ${e.runtimeType}');
      _problem = e is AssistantProblem ? e.message : _failed;
    }
    if (mounted) setState(() => _busy = false);
  }

  void _close() => setState(() => _draft = _log = null);

  void _save(String text) {
    final app = AppScope.read(context);
    app.savePatient(widget.patient
      ..summary = text.trim()
      ..summaryOn = DateTime.now());
    if (_log != null) app.noteTaken(_log!, 'summary');
    _close();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.patient, draft = _draft;
    if (draft != null) {
      return Panel(title: 'Summary', children: [
        if (_log != null) DraftNotice(_log!),
        Field('Check and correct it before you save',
            value: draft, lines: 4, onChanged: (x) => setState(() => _draft = x)),
        Picks(children: [
          FilledButton(
              onPressed: draft.trim().isEmpty ? null : () => _save(draft), child: const Text('Save summary')),
          TextButton(onPressed: _close, child: const Text('Discard')),
        ]),
      ]);
    }
    return Panel(title: 'Summary', children: [
      if (p.summary.isEmpty) const Text('No summary saved.', style: TextStyle(color: muted)) else Text(p.summary),
      if (p.summaryOn case final d?)
        Text('Saved on ${dateText(d)}. Later changes to the record are not in it.', style: const TextStyle(color: muted)),
      if (_problem != null) Notice(_problem!, tone: Tone.bad),
      Picks(children: [
        OutlinedButton(
            onPressed: _busy ? null : _ask,
            child: Text(_busy
                ? 'Writing…'
                : p.summary.isEmpty
                    ? 'Draft a summary'
                    : 'Draft a new one')),
        if (p.summary.isNotEmpty)
          TextButton(onPressed: () => setState(() => _draft = p.summary), child: const Text('Edit')),
        SentView(_input),
      ]),
    ]);
  }
}

/// Connects the app to the clinic server, in Settings.
class AssistantSettings extends StatefulWidget {
  const AssistantSettings({super.key});
  @override
  State<AssistantSettings> createState() => _AssistantSettingsState();
}

class _AssistantSettingsState extends State<AssistantSettings> {
  var _address = 'http://127.0.0.1:8787', _code = '';
  var _busy = false;
  (String, Tone)? _result;

  Future<void> _check(ClaudeAssistant? s) async {
    if (s == null) {
      setState(() => _result = (
            'Enter the address from the server window. For another computer, it must start with https.',
            Tone.bad
          ));
      return;
    }
    final app = AppScope.read(context);
    setState(() {
      _busy = true;
      _result = null;
    });
    try {
      final hasKey = await s.check();
      if (app.server != s) await app.saveServer(s);
      _result = hasKey
          ? ('The server is running and has a Claude key.', Tone.good)
          : ('Connected, but the server has no Claude key yet, so it cannot answer.', Tone.warn);
    } on AssistantProblem catch (e) {
      _result = (e.message, Tone.bad);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), server = app.server;
    return Panel(title: 'Assistant', children: [
      Text(server == null
          ? 'The assistant gives made-up practice replies. To use Claude, open the clinic server on this computer and '
              'copy the address and access code from its window.'
          : 'Connected to the clinic server at ${server.server}. When you ask the assistant, the visit is sent to '
              "Claude without the patient's name or phone number."),
      const Text('The Claude API key goes in the server window, never here.', style: TextStyle(color: muted)),
      if (server == null) ...[
        Field('Server address', value: _address, onChanged: (x) => _address = x),
        Field('Access code', value: _code, onChanged: (x) => _code = x),
      ],
      if (_result case (final text, final tone)) Notice(text, tone: tone),
      Picks(children: [
        if (server == null)
          FilledButton(
              onPressed: _busy
                  ? null
                  : () {
                      final a = ClaudeAssistant.address(_address);
                      _check(a == null ? null : ClaudeAssistant(a, _code.trim()));
                    },
              child: Text(_busy ? 'Checking…' : 'Connect'))
        else ...[
          OutlinedButton(
              onPressed: _busy ? null : () => _check(server), child: Text(_busy ? 'Checking…' : 'Check connection')),
          TextButton(
              onPressed: _busy
                  ? null
                  : () {
                      setState(() => _result = null);
                      app.saveServer(null);
                    },
              child: const Text('Disconnect')),
        ],
      ]),
    ]);
  }
}
