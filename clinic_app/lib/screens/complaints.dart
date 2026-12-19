import 'package:flutter/material.dart' hide Page;

import '../app_state.dart';
import '../models.dart';
import '../ui.dart';
import 'assistant_panel.dart';

/// Finds a complaint in the long list, or takes one typed by the doctor.
class ComplaintSearch extends StatefulWidget {
  final String label, taken;

  /// Already added, so not offered again. [taken] says where they are.
  final List<String> have;
  final ValueChanged<String> onAdd;
  const ComplaintSearch(this.label, {super.key, required this.have, required this.taken, required this.onAdd});
  @override
  State<ComplaintSearch> createState() => _ComplaintSearchState();
}

class _ComplaintSearchState extends State<ComplaintSearch> {
  var _query = '';

  void _add(String x) {
    widget.onAdd(x);
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final typed = app.tidyComplaint(_query);
    final matches = app.findComplaints(_query).where((x) => !widget.have.contains(x)).take(8).toList();
    final already = widget.have.any((x) => x.toLowerCase() == typed.toLowerCase());
    return Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8, children: [
      Field(widget.label,
          value: _query,
          hint: 'Such as: dizziness',
          maxLength: 60,
          onChanged: (x) => setState(() => _query = x)),
      if (typed.isNotEmpty)
        Picks(children: [
          for (final x in matches) Pick(x, on: false, onTap: () => _add(x)),
          if (already)
            Text('$typed is already ${widget.taken}.', style: const TextStyle(color: muted))
          else if (!matches.contains(typed))
            OutlinedButton(onPressed: () => _add(typed), child: Text('Add "$typed"')),
        ]),
    ]);
  }
}

/// The complaints part of a visit.
class ComplaintPanel extends StatelessWidget {
  final Visit visit;
  final Patient patient;
  final void Function(void Function(Visit v)) onEdit;
  const ComplaintPanel({super.key, required this.visit, required this.patient, required this.onEdit});

  static const _times = ['1 day', '2 days', '3 days', '1 week', '2 weeks', '1 month'];

  @override
  Widget build(BuildContext context) {
    final v = visit;
    return Panel(title: 'Complaints', children: [
      Picks.many(AppScope.of(context).complaintButtons, v.complaints, (x) => onEdit((v) => v.toggleComplaint(x))),
      ComplaintSearch('Find or type another complaint',
          have: v.complaints, taken: 'on this visit', onAdd: (x) => onEdit((v) => v.complaints.add(x))),
      for (final x in v.complaints)
        Container(
          key: ValueKey(x),
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 4, 8, 12),
          decoration: BoxDecoration(border: Border.all(color: line), borderRadius: BorderRadius.circular(10)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4, children: [
            Row(children: [
              Expanded(
                  child: Text('$x: for how long?', style: const TextStyle(fontWeight: FontWeight.w700))),
              TextButton(
                  onPressed: () => onEdit((v) => v.toggleComplaint(x)),
                  child: Text('Remove', semanticsLabel: 'Remove $x', style: const TextStyle(color: red))),
            ]),
            Picks(children: [
              for (final t in _times)
                Pick(t,
                    on: v.complaintTimes[x] == t,
                    onTap: () => onEdit((v) => v.setComplaintTime(x, v.complaintTimes[x] == t ? '' : t))),
            ]),
            SizedBox(
              width: 260,
              child: Field('Or type it',
                  value: v.complaintTimes[x] ?? '',
                  hint: 'Such as: 10 days, on and off',
                  maxLength: 40,
                  onChanged: (t) => onEdit((v) => v.setComplaintTime(x, t))),
            ),
          ]),
        ),
      Field('Notes', value: v.note, lines: 2, onChanged: (x) => onEdit((v) => v.note = x)),
      NotesHelper(visit: v, patient: patient, onEdit: onEdit),
    ]);
  }
}

/// Settings: which complaints show as buttons.
class ComplaintButtonsPanel extends StatelessWidget {
  const ComplaintButtonsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), buttons = app.complaintButtons;
    return Panel(title: 'Complaint buttons', children: [
      const Text('These show as buttons on every visit. About 15 is quickest to use; the rest are found by typing.',
          style: TextStyle(color: muted)),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final x in buttons)
          InputChip(
            label: Text(x, style: const TextStyle(fontSize: 16, color: ink)),
            backgroundColor: Colors.white,
            side: const BorderSide(color: border),
            materialTapTargetSize: MaterialTapTargetSize.padded,
            deleteButtonTooltipMessage: 'Remove $x',
            onDeleted: () => app.saveComplaintButtons([...buttons]..remove(x)),
          ),
      ]),
      ComplaintSearch('Add a button',
          have: buttons, taken: 'a button', onAdd: (x) => app.saveComplaintButtons([...buttons, x])),
    ]);
  }
}
