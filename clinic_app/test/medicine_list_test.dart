import 'dart:io';

import 'package:clinic_app/app_state.dart';
import 'package:clinic_app/medicine_list.dart';
import 'package:clinic_app/medicine_list_io.dart' as files;
import 'package:clinic_app/store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the list next to the app is used, and the app works without it', () async {
    final box = await Directory.systemTemp.createTemp('list');
    addTearDown(() => box.delete(recursive: true));
    files.appFolder = box;
    final app = AppState(MemoryStore()), file = File('${box.path}/$medicineListFile');
    await app.load();
    await loadMedicineList(app);
    expect((app.extraNames.length, app.findGenerics('zuclopenthixol').length), (0, 0));
    expect(app.findGenerics('paracetamol'), isNotEmpty);
    file.writeAsStringSync('some other file');
    await loadMedicineList(app);
    expect(app.extraNames, isEmpty);
    File('../medicine-list/$medicineListFile').copySync(file.path);
    await loadMedicineList(app);
    expect(app.extraNames.length, greaterThan(9000));
    expect(app.findGenerics('zuclopenthixol'), isNotEmpty);
  });
}
