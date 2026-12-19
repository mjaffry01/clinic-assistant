import 'dart:io';

import 'package:flutter/foundation.dart';

import 'medicine_list.dart';

final _env = Platform.environment;

/// Next to the records, so updates and uninstalling leave it in place.
@visibleForTesting
var keepIn = Directory('${_env['APPDATA']}\\com.clinicassistant\\clinic_app');

@visibleForTesting
var lookIn = [
  for (final f in ['Downloads', 'Desktop', 'OneDrive\\Desktop']) Directory('${_env['USERPROFILE']}\\$f'),
];

File get _kept => File('${keepIn.path}\\$medicineListFile');

Future<List<String>?> _read(File f) async {
  try {
    return await f.length() > 5000000 ? null : readMedicineList(await f.readAsString());
  } catch (_) {
    return null;
  }
}

Future<List<String>?> keptList() => _read(_kept);

Future<List<String>?> findAndKeepList() async {
  for (final folder in lookIn) {
    final f = File('${folder.path}\\$medicineListFile'), names = await _read(f);
    if (names == null) continue;
    await keepIn.create(recursive: true);
    await f.copy(_kept.path);
    return names;
  }
  return null;
}

Future<void> removeKeptList() async {
  if (await _kept.exists()) await _kept.delete();
}
