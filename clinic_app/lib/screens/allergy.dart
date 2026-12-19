import 'package:flutter/material.dart' hide Page;

import '../app_state.dart';
import '../models.dart';
import '../rules.dart';
import '../seed.dart';
import '../ui.dart';

/// One recorded allergy, with what is still worth asking.
class AllergyCard extends StatelessWidget {
  final Allergy allergy;
  final VoidCallback? onEdit, onRemove;
  const AllergyCard(this.allergy, {super.key, this.onEdit, this.onRemove});
  @override
  Widget build(BuildContext context) {
    final a = allergy, question = allergyQuestion(a), group = avoidedGroup(a);
    final facts = [
      [a.reaction, ...a.symptoms].where((x) => x.isNotEmpty).join(', '),
      a.details.trim(),
      [
        if (a.when.trim().isNotEmpty) 'When: ${a.when.trim()}',
        if (a.soon.trim().isNotEmpty) 'Started: ${a.soon.trim()}',
        if (a.route.isNotEmpty) a.route,
      ].join('. '),
      if (a.kind == 'Medicine') 'Avoid: ${group == null ? 'only this medicine' : 'all in the group $group'}',
      if (a.tolerated.trim().isNotEmpty) 'Taken safely: ${a.tolerated.trim()}',
      [
        a.certainty.isEmpty ? 'Not confirmed' : a.certainty,
        if (a.checkedBy.trim().isNotEmpty) a.checkedBy.trim(),
        if (a.checkedOn case final d?) dateText(d),
      ].join(', '),
    ].where((x) => x.isNotEmpty);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 8),
      decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: a.active ? red : line),
          borderRadius: BorderRadius.circular(8)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
        Text(a.name, style: const TextStyle(fontWeight: FontWeight.w700)),
        for (final f in facts) Text(f, style: const TextStyle(fontSize: 15, color: muted)),
        if (a.reaction.isEmpty)
          const Text('What happened is not recorded.',
              style: TextStyle(fontSize: 15, color: red, fontWeight: FontWeight.w600)),
        if (question != null) Text(question, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        if (onEdit != null)
          Picks(children: [
            TextButton(
                onPressed: onEdit, child: Text('Add details', semanticsLabel: 'Add details for ${a.name}')),
            TextButton(onPressed: onRemove, child: Text('Remove', semanticsLabel: 'Remove ${a.name}')),
          ]),
      ]),
    );
  }
}

/// The details of one allergy. Returns the [Allergy], or nothing if the doctor goes back.
class AllergyScreen extends StatefulWidget {
  final Allergy? existing;
  const AllergyScreen({super.key, this.existing});
  @override
  State<AllergyScreen> createState() => _AllergyScreenState();
}

class _AllergyScreenState extends State<AllergyScreen> {
  late final _a = widget.existing ?? Allergy();
  late final _oldCertainty = _a.certainty;
  var _missing = false;

  void _set(VoidCallback f) => setState(() {
        f();
        _missing = false;
      });

  void _save() {
    if (_a.name.isEmpty) {
      setState(() => _missing = true);
      return;
    }
    if (_a.certainty != _oldCertainty) {
      _a.checkedOn = _a.certainty.isEmpty || _a.certainty == saidByPatient ? null : DateTime.now();
    }
    Navigator.of(context).pop(_a);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final medicine = _a.kind == 'Medicine', typed = _a.substance.trim();
    final group = _a.group.isNotEmpty ? _a.group : groupInName(typed);
    final question = allergyQuestion(_a);
    final known = typed.length < 4 || group != null || app.findMedicines(typed).isNotEmpty || app.findGenerics(typed).isNotEmpty;
    Widget one(List<String> all, String value, void Function(String) pick) => Picks(
        children: [for (final x in all) Pick(x, on: value == x, onTap: () => _set(() => pick(value == x ? '' : x)))]);
    return Page(
      title: 'Allergy details',
      back: 'Patient details',
      left: [
        Panel(title: 'What caused it?', children: [
          Picks(children: [
            for (final k in allergyKinds) Pick(k, on: _a.kind == k, onTap: () => _set(() => _a.kind = k)),
          ]),
          if (_a.group.isNotEmpty) Text('Group: ${_a.group}', style: const TextStyle(fontWeight: FontWeight.w600)),
          Field(medicine ? "Exact medicine, or the patient's own words" : 'Exact substance',
              value: _a.substance, onChanged: (x) => _set(() => _a.substance = x)),
          if (allergyExamples[_a.kind] case final list?)
            Picks(children: [
              for (final x in list) Pick(x, on: typed == x, onTap: () => _set(() => _a.substance = typed == x ? '' : x)),
            ]),
          if (question != null) Notice(question, tone: Tone.warn),
          if (medicine && !known)
            const Notice(
                'The app does not know this name. If it is a brand, write its salt as well, so the app can check other brands.',
                tone: Tone.warn),
          if (_a.kind == 'Food' || _a.kind == 'Ingredient')
            const Text('The app does not know what is in each brand. It reminds you to read the pack.',
                style: TextStyle(color: muted)),
          if (medicine && group != null && typed.isNotEmpty) ...[
            const SubHeading('What must be avoided?'),
            Picks(children: [
              Pick('All in the group $group', on: _a.wholeGroup, onTap: () => _set(() => _a.wholeGroup = true)),
              Pick('Only this medicine', on: !_a.wholeGroup, onTap: () => _set(() => _a.wholeGroup = false)),
            ]),
          ],
        ]),
        Panel(title: 'How was it taken?', children: [
          one(const ['By mouth', 'Injection', 'Drip', 'On the skin', 'Eye or ear drops', 'During surgery'], _a.route,
              (x) => _a.route = x),
          Field('When did it happen?', value: _a.when, hint: 'Such as 2022, or as a child', onChanged: (x) => _a.when = x),
          Field('How soon after the dose?',
              value: _a.soon, hint: 'Such as 10 minutes, or day 5', onChanged: (x) => _a.soon = x),
        ]),
      ],
      right: [
        Panel(title: 'What happened?', children: [
          one(reactionTypes, _a.reaction, (x) => _a.reaction = x),
          if (_a.reaction == sideEffectOnly)
            const Text('The app will warn about a side effect but will not stop the medicine.', style: TextStyle(color: muted)),
          const SubHeading('Symptoms'),
          Picks.many(reactionSymptoms, _a.symptoms, (x) => _set(() => toggleIn(_a.symptoms, x))),
          Field('Anything else, such as a diagnosis or hospital stay',
              value: _a.details, lines: 2, onChanged: (x) => _a.details = x),
        ]),
        Panel(title: 'How sure is it?', children: [
          one(const [saidByPatient, allergyConfirmed, allergyRuledOut], _a.certainty, (x) => _a.certainty = x),
          if (_a.certainty == allergyRuledOut)
            const Notice('It stays in the record, but the app will no longer check medicines against it.', tone: Tone.warn),
          if (_a.certainty == allergyConfirmed || _a.certainty == allergyRuledOut)
            Field('Who checked it?', value: _a.checkedBy, onChanged: (x) => _a.checkedBy = x),
          if (medicine)
            Field('Similar medicines taken safely since',
                value: _a.tolerated, onChanged: (x) => _a.tolerated = x),
          if (_missing) const Notice('Write what caused it.', tone: Tone.bad),
          SizedBox(width: double.infinity, child: FilledButton(onPressed: _save, child: const Text('Save allergy'))),
        ]),
      ],
    );
  }
}
