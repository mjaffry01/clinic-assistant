import 'dart:io';

import 'package:flutter/foundation.dart';

import 'medicine_list.dart';

@visibleForTesting
var appFolder = File(Platform.resolvedExecutable).parent;

Future<List<String>?> installedList() async {
  try {
    return readMedicineList(await File('${appFolder.path}${Platform.pathSeparator}$medicineListFile').readAsString());
  } catch (e) {
    debugPrint('No medicine list: ${e.runtimeType}');
    return null;
  }
}
