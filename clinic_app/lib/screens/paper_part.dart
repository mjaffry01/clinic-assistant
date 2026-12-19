import 'package:flutter/material.dart' hide Page;

import '../app_state.dart';
import '../assistant.dart';
import '../models.dart';
import '../claude_assistant.dart';
import '../ui.dart';
import 'assistant_panel.dart';

/// One text the doctor can change on the paper.
class PartField {
  final String label, value;
  final void Function(Visit v, String x) save;
  const PartField(this.label, this.value, this.save);
}

/// A piece of the paper that opens on a right-click, or a long press on a phone.
class PaperPart extends StatelessWidget {
  final String name;
  final List<PartField> fields;

  /// What the piece says when it has nothing that can be changed here.
  final String says;
  final Widget child;
  const PaperPart(this.name, {super.key, this.fields = const [], this.says = '', required this.child});
  @override
  Widget build(BuildContext context) => child;
}

/// Changes one piece of the prescription, with a question to Claude if the doctor has a doubt.
class PartDialog extends StatefulWidget {
  final Visit visit;
  final Patient patient;
  final PaperPart part;

  /// A finished prescription can be asked about but not changed.
  final bool locked;
  const PartDialog({super.key, required this.visit, required this.patient, required this.part, required this.locked});
  @override
  State<PartDialog> createState() => _PartDialogState();
}

class _PartDialogState extends State<PartDialog> {
  late final _text = {for (final f in widget.part.fields) f.label: f.value};
  final _used = <String>{};
  var _question = '';
  PartAnswer? _reply;
  String? _log, _problem;
  var _busy = false;

  Map<String, dynamic> get _input {
    final v = widget.visit;
    return partInput(v, widget.patient, AppScope.read(context).history(v.patientId).where((x) => x.id != v.id),
        part: widget.part.name, text: _text.isEmpty ? {widget.part.name: widget.part.says} : _text, question: _question);
  }

  Future<void> _ask() async {
    setState(() {
      _busy = true;
      _problem = _reply = null;
    });
    try {
      final (reply, log) = await AppScope.read(context).askAssistant(AssistantTask.ask, _input, PartAnswer.fromJson);
      _reply = reply;
      _log = log;
    } catch (e) {
      debugPrint('Assistant failed: ${e.runtimeType}');
      _problem = e is AssistantProblem ? e.message : 'No reply from the assistant right now. You can still change the text.';
    }
    if (mounted) setState(() => _busy = false);
  }

  void _save() {
    final app = AppScope.read(context);
    app.edit(widget.visit, (v) {
      for (final f in widget.part.fields) {
        if (_text[f.label] != f.value) f.save(v, _text[f.label]!.trim());
      }
    });
    if (_log != null) {
      for (final x in _used) {
        app.noteTaken(_log!, '${widget.part.name}: $x');
      }
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final part = widget.part, r = _reply, can = !widget.locked && part.fields.isNotEmpty;
    bool changed(String label) => part.fields.any((f) => f.label == label && _text[label] != f.value);
    return AlertDialog(
      title: Text(part.name),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
            if (can)
              for (final f in part.fields)
                Field(f.label, value: _text[f.label]!, lines: 2, onChanged: (x) => setState(() => _text[f.label] = x))
            else ...[
              for (final f in part.fields) Text(f.value),
              if (part.says.isNotEmpty) Text(part.says),
              Text(
                  widget.locked
                      ? 'This prescription is finished, so it cannot be changed here.'
                      : 'Go back to the visit or the patient to change this.',
                  style: const TextStyle(color: muted)),
            ],
            if (changed('In English') && _text.containsKey('In Hindi') && !changed('In Hindi'))
              const Notice('You changed the English line only. The Hindi line still says the old text.', tone: Tone.bad),
            const Divider(),
            Field('In doubt? Ask Claude about this',
                value: _question, lines: 2, onChanged: (x) => setState(() => _question = x)),
            Picks(children: [
              OutlinedButton(
                  onPressed: _busy || _question.trim().isEmpty ? null : _ask, child: Text(_busy ? 'Asking…' : 'Ask Claude')),
              SentView(_input),
            ]),
            if (_problem != null) Notice(_problem!, tone: Tone.bad),
            if (r != null) ...[
              DraftNotice(_log!),
              Text(r.answer),
              if (can)
                for (final c in r.changes.entries)
                  if (_text.containsKey(c.key))
                    Notice('Suggested for "${c.key}": ${c.value}',
                        action: _text[c.key] == c.value
                            ? const Text('In the box above. Save to keep it.')
                            : OutlinedButton(
                                onPressed: () => setState(() {
                                      _text[c.key] = c.value;
                                      _used.add(c.key);
                                    }),
                                child: const Text('Use this text'))),
            ],
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(can ? 'Cancel' : 'Close')),
        if (can) FilledButton(onPressed: _save, child: const Text('Save change')),
      ],
    );
  }
}
