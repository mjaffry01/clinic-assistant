import 'allergy.dart';
import 'package:flutter/material.dart' hide Page;

import '../app_state.dart';
import '../models.dart';
import '../rules.dart';
import '../ui.dart';
import 'assistant_panel.dart';
import 'preview.dart';
import 'register.dart';
import 'visit.dart';

class PatientScreen extends StatelessWidget {
  final String id;
  const PatientScreen(this.id, {super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final found = app.patients[id];
    if (found == null) return const SizedBox(); // removed, and the page is closing
    final p = found;
    final now = DateTime.now();
    final past = app.history(id);
    final open = app.openVisit(id);
    final lastRx = past.where((v) => v.rx.isNotEmpty).firstOrNull;

    void start({Visit? repeat}) {
      final v = app.startVisit(id, status: VisitStatus.inRoom);
      AddResult? result;
      if (repeat != null) result = app.addItems(v, [for (final r in repeat.rx) r.fresh()]);
      push(
          context,
          VisitScreen(v.id,
              message: result == null
                  ? null
                  : (
                      added: [
                        if (result.added.isNotEmpty)
                          'From ${dateText(repeat!.date)}: ${result.added.join(', ')}. Check each one before you print.'
                        else if (result.blocked.isEmpty)
                          'These medicines are already on the visit.',
                      ],
                      blocked: result.blocked
                    )));
    }

    final readings = past.where((v) => v.vital('BP').isNotEmpty || v.vital('Weight kg').isNotEmpty).take(8).toList();
    Widget fact(String label, String value, {Color color = ink}) =>
        Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
          SizedBox(width: 140, child: Text(label, style: const TextStyle(color: muted))),
          Expanded(child: Text(value, style: TextStyle(color: color, fontWeight: FontWeight.w500))),
        ]);

    return Page(
      title: p.name,
      subtitle: '${p.aboutAt(now)} · ${p.phone}',
      back: 'Today',
      actions: [
        if (p.hasAllergy) AllergyBadge(p.allergyText),
        FilledButton(
            onPressed: start,
            child: Text(open == null
                ? 'New visit'
                : open.status == VisitStatus.waiting
                    ? 'Start visit'
                    : 'Continue visit')),
        if (lastRx != null)
          OutlinedButton(onPressed: () => start(repeat: lastRx), child: const Text('Repeat last prescription')),
      ],
      above: [
        if (open != null && !sameDay(open.date, now)) ...[
          Notice('The visit from ${dateText(open.date)} was not finished. Finish it before you start a new one.',
              tone: Tone.warn),
          const SizedBox(height: 16),
        ],
      ],
      left: [
        Panel(title: 'Past visits', children: [
          if (past.isEmpty) const Text('No finished visits yet.', style: TextStyle(color: muted)),
          for (final (i, v) in past.indexed)
            ExpansionTile(
              key: PageStorageKey(v.id),
              initiallyExpanded: i == 0,
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 16),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              shape: const Border(top: BorderSide(color: line)),
              collapsedShape: const Border(top: BorderSide(color: line)),
              title: Text(v.diagnosis.isEmpty ? 'No diagnosis entered' : v.diagnosis,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              subtitle: Text(dateText(v.date), style: const TextStyle(color: muted)),
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8, children: [
                  if (v.complaints.isNotEmpty || v.note.isNotEmpty)
                    fact('Complaint', [v.complaintText, v.note].where((x) => x.isNotEmpty).join('. ')),
                  for (final r in v.rx)
                    fact('Prescribed',
                        '${r.medicine.salt}${r.brand.isEmpty ? '' : ' (${r.brand})'}: ${doseText(r).en}'),
                  if (v.answered.isNotEmpty)
                    fact('Asked and found', [for (final e in v.answered.entries) '${e.key} ${e.value}'].join('\n')),
                  if (v.summary.trim().isNotEmpty) fact('Summary', v.summary.trim()),
                  if (v.proved) fact('Proved by', v.proof),
                  if (v.suspected.trim().isNotEmpty) fact('Suspected', v.suspected.trim()),
                  if (v.tests.isNotEmpty) fact('Tests', v.tests.join(', ')),
                  for (final e in v.reported.entries) fact('Result', '${e.key}: ${e.value}'),
                  if (v.advice.isNotEmpty) fact('Advice', v.advice),
                  if (v.checkText.isNotEmpty) fact('To check next', v.checkText),
                  OutlinedButton(
                      onPressed: () => push(context, PreviewScreen(v.id)), child: const Text('Open prescription')),
                  if (v.copies.isNotEmpty) ...[
                    const Text('Stored copies, as printed, sent or finished', style: TextStyle(color: muted)),
                    Picks(children: [
                      for (final (i, c) in v.copies.indexed)
                        TextButton(
                            onPressed: () => push(context, PreviewScreen(v.id, copy: i)),
                            child: Text(whenText(DateTime.parse(c['on'])))),
                    ]),
                  ],
                ]),
              ],
            ),
        ]),
      ],
      right: [
        Panel(title: 'Health summary', children: [
          fact('Allergy', p.allergyLine, color: p.hasAllergy ? red : ink),
          for (final a in p.allergyList) AllergyCard(a),
          fact('Long-term illness', p.illnesses.isEmpty ? 'None recorded' : p.illnesses.join(', ')),
          fact('Regular medicines', p.regularMedicines.isEmpty ? 'None recorded' : p.regularMedicines),
          if (p.food.isNotEmpty) fact('Food', p.food),
          if (p.guardian.isNotEmpty) fact('Guardian', p.guardian),
          fact('Instructions in', p.language),
          OutlinedButton(
              onPressed: () => push(context, RegisterScreen(existing: p)), child: const Text('Edit details')),
          if (app.canRemovePatient(id))
            TextButton(
                onPressed: () async {
                  final nav = Navigator.of(context);
                  if (!await confirmRemove(context, 'Remove ${p.name}?',
                      'This patient and their visits are deleted and cannot be brought back.',
                      yes: 'Remove')) {
                    return;
                  }
                  nav.pop();
                  await app.removePatient(id);
                },
                child: const Text('Remove patient', style: TextStyle(color: red))),
        ]),
        SummaryPanel(p),
        if (readings.isNotEmpty)
          Panel(title: 'BP and weight', children: [
            Table(children: [
              const TableRow(children: [
                Text('Visit', style: TextStyle(color: muted)),
                Text('BP', style: TextStyle(color: muted)),
                Text('Weight', style: TextStyle(color: muted)),
              ]),
              for (final v in readings)
                TableRow(children: [
                  for (final x in [
                    dateText(v.date),
                    v.vital('BP').isEmpty ? '–' : v.vital('BP'),
                    v.vital('Weight kg').isEmpty ? '–' : '${v.vital('Weight kg')} kg',
                  ])
                    Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(x)),
                ]),
            ]),
          ]),
      ],
    );
  }
}
