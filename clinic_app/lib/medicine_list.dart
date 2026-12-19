import 'dart:convert';

import 'app_state.dart';
import 'medicine_list_web.dart' if (dart.library.io) 'medicine_list_io.dart' as files;

const medicineListFile = 'ClinicAssistantMedicineList.txt';

/// The names in the C-DAC medicine file, or null if it is another file.
List<String>? readMedicineList(String text) {
  final lines = const LineSplitter().convert(text);
  if (lines.isEmpty || lines.first != '# Clinic Assistant medicine list 1') return null;
  final names = [for (final l in lines) if (l.trim().isNotEmpty && !l.startsWith('#')) l.trim()];
  return names.length < 1000 ? null : names;
}

/// Reads the list kept next to the records. Without one, the app has only its own shorter list.
Future<void> loadMedicineList(AppState app) async {
  final names = await files.keptList();
  if (names != null) app.extraNames = names;
}

/// Looks for the file in Downloads and on the desktop and keeps a copy. False if it is not there.
Future<bool> addMedicineList(AppState app) async {
  final names = await files.findAndKeepList();
  if (names != null) app.extraNames = names;
  return names != null;
}

Future<void> removeMedicineList(AppState app) async {
  await files.removeKeptList();
  app.extraNames = const [];
}
