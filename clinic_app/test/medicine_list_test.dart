import 'dart:io';

import 'package:clinic_app/app_state.dart';
import 'package:clinic_app/lock.dart';
import 'package:clinic_app/main.dart';
import 'package:clinic_app/medicine_list.dart';
import 'package:clinic_app/medicine_list_io.dart' as files;
import 'package:clinic_app/store.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory box;
  late AppState app;
  final given = File('../medicine-list/$medicineListFile');
  setUp(() async {
    box = await Directory.systemTemp.createTemp('list');
    files.keepIn = Directory('${box.path}\\records');
    files.lookIn = [await Directory('${box.path}\\Downloads').create()];
    app = AppState(MemoryStore());
    await app.load();
  });
  tearDown(() => box.delete(recursive: true));

  test('the list is added from Downloads, kept, and can be removed', () async {
    expect(app.findGenerics('paracetamol'), isNotEmpty, reason: 'the built-in list works alone');
    final before = app.findGenerics('zuclopenthixol').length;
    expect(await addMedicineList(app), isFalse);
    File('${box.path}\\Downloads\\$medicineListFile').writeAsStringSync('some other file');
    expect(await addMedicineList(app), isFalse);
    given.copySync('${box.path}\\Downloads\\$medicineListFile');
    expect(await addMedicineList(app), isTrue);
    expect(app.findGenerics('zuclopenthixol').length, greaterThan(before));
    final again = AppState(MemoryStore());
    await again.load();
    await loadMedicineList(again);
    expect(again.extraNames.length, app.extraNames.length);
    await removeMedicineList(app);
    expect((app.extraNames.length, app.findGenerics('zuclopenthixol').length), (0, before));
  }, skip: !Platform.isWindows);

  testWidgets('Settings says where to put the file', (t) async {
    t.view.physicalSize = const Size(1400, 4000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ClinicApp(state: app, lock: AppLock(MemoryStore())));
    await t.pumpAndSettle();
    await t.tap(find.text('Settings'));
    await t.pumpAndSettle();
    await t.runAsync(() async {
      await t.tap(find.text('Add the list'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pumpAndSettle();
    expect(find.textContaining('was not found in Downloads'), findsOneWidget);
  });

  test('the list is not inside the app, because anyone can download the setup', () {
    final own = [for (final f in Directory('lib').listSync(recursive: true)) if (f is File) f.readAsStringSync()].join();
    expect(own, isNot(contains('Zuclopenthixol acetate 50 mg/mL')));
  });
}
