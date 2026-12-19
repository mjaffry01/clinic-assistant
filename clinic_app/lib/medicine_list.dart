import 'dart:convert';

import 'app_state.dart';
import 'medicine_list_web.dart' if (dart.library.io) 'medicine_list_io.dart' as files;

/// The C-DAC names. The setup puts this file next to the app, so each update brings the newest list.
const medicineListFile = 'ClinicAssistantMedicineList.txt';

/// The names in the file, or null if it is another file.
List<String>? readMedicineList(String text) {
  final lines = const LineSplitter().convert(text);
  if (lines.isEmpty || lines.first != '# Clinic Assistant medicine list 1') return null;
  final names = [for (final l in lines) if (l.trim().isNotEmpty && !l.startsWith('#')) l.trim()];
  return names.length < 1000 ? null : names;
}

/// Without the file, the app has only its own shorter list.
Future<void> loadMedicineList(AppState app) async {
  final names = await files.installedList();
  if (names != null) app.extraNames = names;
}
