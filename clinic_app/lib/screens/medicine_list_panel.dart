import 'package:flutter/material.dart' hide Page;

import '../app_state.dart';
import '../medicine_list.dart';
import '../ui.dart';

/// Adds the longer list of medicine names, which comes as its own file.
class MedicineListPanel extends StatefulWidget {
  const MedicineListPanel({super.key});
  @override
  State<MedicineListPanel> createState() => _MedicineListPanelState();
}

class _MedicineListPanelState extends State<MedicineListPanel> {
  String? _problem;

  Future<void> _do(Future<bool> Function(AppState app) job, String problem) async {
    final app = AppScope.read(context);
    var ok = false;
    try {
      ok = await job(app);
    } catch (e) {
      debugPrint('Medicine list: ${e.runtimeType}');
    }
    if (mounted) setState(() => _problem = ok ? null : problem);
  }

  @override
  Widget build(BuildContext context) {
    final n = AppScope.of(context).extraNames.length;
    return Panel(title: 'Medicine suggestions', children: [
      Text(
          n > 0
              ? 'The C-DAC list is added: $n more names to choose from.'
              : 'For about 9,000 more names, put the file $medicineListFile in Downloads or on the desktop, then tap Add the list.',
          style: const TextStyle(color: muted)),
      if (n > 0)
        OutlinedButton(
            onPressed: () => _do((app) async {
                  await removeMedicineList(app);
                  return true;
                }, 'The list could not be removed.'),
            child: const Text('Remove the list', style: TextStyle(color: red)))
      else
        FilledButton(
            onPressed: () => _do(addMedicineList, 'The file was not found in Downloads or on the desktop.'),
            child: const Text('Add the list')),
      if (_problem case final p?) Notice(p, tone: Tone.warn),
    ]);
  }
}
