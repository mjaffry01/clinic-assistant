import 'package:flutter/material.dart' hide Page;

import '../app_state.dart';
import '../ui.dart';
import '../version.dart';

/// Says that a new version is ready. On the first screen only, so it never interrupts a visit.
class UpdateNotice extends StatelessWidget {
  /// In Settings it also shows the version and checks on request.
  final bool inSettings;
  const UpdateNotice({super.key, this.inSettings = false});

  @override
  Widget build(BuildContext context) {
    final updater = AppScope.of(context).updater;
    if (updater == null) return inSettings ? const Text('Version $appVersion', style: TextStyle(color: muted)) : const SizedBox();
    return ListenableBuilder(
      listenable: updater,
      builder: (context, _) {
        final u = updater.found, busy = updater.progress;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
          if (inSettings)
            Picks(children: [
              Text('Version ${updater.current}'),
              OutlinedButton(
                  onPressed: updater.checking || busy != null ? null : updater.check,
                  child: Text(updater.checking ? 'Checking…' : 'Check for updates')),
            ]),
          if (u != null && (inSettings || !updater.later))
            Notice(
                'New version ${u.version} is ready.${u.notes.isEmpty ? '' : '\n${u.notes}'}\n'
                'Your patients and settings stay. The app closes, updates and opens again.',
                action: busy != null
                    ? Text(busy < 1 ? 'Downloading, ${(busy * 100).round()}%' : 'Starting the update…')
                    : Picks(children: [
                        FilledButton(onPressed: updater.update, child: const Text('Update now')),
                        if (!inSettings) TextButton(onPressed: updater.postpone, child: const Text('Later')),
                      ])),
          if (updater.message case final m? when inSettings || u != null) Notice(m, tone: u == null ? Tone.info : Tone.bad),
          if (!inSettings && u != null && !updater.later) const SizedBox(height: 4),
        ]);
      },
    );
  }
}
