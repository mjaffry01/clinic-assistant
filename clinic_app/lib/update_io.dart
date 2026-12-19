import 'dart:io';

import 'package:flutter/foundation.dart';

import 'app_state.dart';
import 'update.dart';
import 'version.dart';

/// Only an app put in place by the setup updates itself, not one run from the build folder.
void startUpdates(AppState app) {
  final home = File(Platform.resolvedExecutable).parent;
  if (!Platform.isWindows || !File('${home.path}\\unins000.exe').existsSync()) return;
  app.updater = Updater((setup, update) async {
    if (!await app.saveAll()) throw const UpdateProblem('Some changes are not saved yet, so the update was stopped.');
    await keepRecords(Directory('${Platform.environment['APPDATA']}\\com.clinicassistant\\clinic_app'));
    final folder = await Directory.systemTemp.createTemp('clinic_update_');
    final file = await File('${folder.path}\\${update.file}').writeAsBytes(setup, flush: true);
    await Process.start(
        file.path, ['/SILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/UPDATED=1', '/MERGETASKS=!vcredist'],
        mode: ProcessStartMode.detached);
    exit(0);
  })
    ..start();
}

/// Copies the records before an update and keeps the last five copies. Like the records, they are not encrypted.
@visibleForTesting
Future<void> keepRecords(Directory folder) async {
  final records = File('${folder.path}\\shared_preferences.json');
  if (!await records.exists()) return;
  final kept = await Directory('${folder.path}\\before-updates').create();
  final now = DateTime.now().toIso8601String().substring(0, 19).replaceAll(':', '-');
  await records.copy('${kept.path}\\$now from $appVersion.json');
  final all = [
    await for (final f in kept.list())
      if (f is File) f
  ]..sort((a, b) => a.path.compareTo(b.path));
  for (final old in all.take(all.length > 5 ? all.length - 5 : 0)) {
    await old.delete();
  }
}
