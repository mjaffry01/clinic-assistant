import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:clinic_app/app_state.dart';
import 'package:clinic_app/lock.dart';
import 'package:clinic_app/main.dart';
import 'package:clinic_app/store.dart';
import 'package:clinic_app/update.dart';
import 'package:clinic_app/update_io.dart';
import 'package:clinic_app/version.dart';
import 'package:crypto/crypto.dart' show sha256;
import 'package:cryptography/cryptography.dart' hide Sha256;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final setup = Uint8List.fromList(List.generate(50000, (i) => i % 251));
  late SimpleKeyPair pair;
  late String key;
  setUpAll(() async {
    pair = await Ed25519().newKeyPair();
    key = base64.encode((await pair.extractPublicKey()).bytes);
  });
  Future<String> signed({String version = '9.0.0', String file = 'Setup-9.0.0.exe'}) async {
    final payload = jsonEncode({
      'version': version, 'file': file, 'size': setup.length, 'sha256': sha256.convert(setup).toString(), 'notes': 'Faster.', //
    });
    return jsonEncode(
        {'payload': payload, 'signature': base64.encode((await Ed25519().sign(utf8.encode(payload), keyPair: pair)).bytes)});
  }

  (Updater, List<Uint8List>) updater(String info, {List<int>? file, int status = 200}) {
    final installed = <Uint8List>[];
    final web = MockClient((r) async => r.url.path.endsWith('update.json')
        ? http.Response(info, status)
        : r.url.toString() == '$releases/download/v9.0.0/Setup-9.0.0.exe'
            ? http.Response.bytes(file ?? setup, 200)
            : http.Response('', 404));
    return (Updater((x, _) async => installed.add(x), web: web, key: key, current: '1.9.0'), installed);
  }

  test('an update needs our signature and a later version', () async {
    expect((await readUpdate(await signed(), key: key)).version, '9.0.0');
    for (final bad in [
      (await signed()).replaceFirst('9.0.0', '9.0.1'),
      await signed(file: r'..\evil.exe'),
      await signed(version: 'new'),
      '<html>',
      '{}',
    ]) {
      await expectLater(readUpdate(bad, key: key), throwsA(isA<UpdateProblem>()));
    }
    await expectLater(readUpdate(await signed()), throwsA(isA<UpdateProblem>()), reason: 'another key');
    expect([newer('1.10.0', '1.9.0'), newer('1.9.0', '1.9.0'), newer('1.8.9', '1.9.0')], [true, false, false]);
    final (u, _) = updater(await signed(version: '1.8.0'));
    await u.check();
    expect((u.found, u.message), (null, 'This is the latest version.'));
  });

  test('only the exact file is installed, and no internet stays quiet', () async {
    final (good, opened) = updater(await signed());
    await good.check();
    await good.update();
    expect((opened.single.length, good.message), (setup.length, null));
    for (final wrong in [[...setup.skip(1), 7], setup.sublist(9), [...setup, 1]]) {
      final (u, never) = updater(await signed(), file: wrong);
      await u.check();
      await u.update();
      expect((never.length, u.progress), (0, null));
      expect(u.message, contains('damaged or changed'));
    }
    final (gone, _) = updater('', status: 404);
    await gone.check(quiet: true);
    expect((gone.message, gone.found), (null, null));
    await gone.check();
    expect(gone.message, isNotNull);
  });

  testWidgets('the first screen offers it, and Later hides it', (t) async {
    final store = MemoryStore(), app = AppState(store);
    await app.load();
    final info = (await t.runAsync(signed))!;
    final (u, opened) = updater(info);
    app.updater = u;
    await t.runAsync(() => u.check(quiet: true));
    await t.pumpWidget(ClinicApp(state: app, lock: AppLock(store)));
    await t.pumpAndSettle();
    expect(find.textContaining('New version 9.0.0 is ready.\nFaster.'), findsOneWidget);
    await t.tap(find.text('Later'));
    await t.pumpAndSettle();
    expect(find.textContaining('New version'), findsNothing);
    await t.runAsync(u.check);
    await t.pumpAndSettle();
    await t.runAsync(() async {
      await t.tap(find.text('Update now'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    expect(opened, hasLength(1));
  });

  test('records are copied before an update, and five copies are kept', () async {
    final folder = await Directory.systemTemp.createTemp('records');
    addTearDown(() => folder.delete(recursive: true));
    await keepRecords(folder);
    expect(folder.listSync(), isEmpty);
    File('${folder.path}/shared_preferences.json').writeAsStringSync('{"a":1}');
    final kept = Directory('${folder.path}/before-updates')..createSync();
    for (var i = 1; i <= 6; i++) {
      File('${kept.path}/2020-01-0$i.json').writeAsStringSync('old');
    }
    await keepRecords(folder);
    final names = [for (final f in kept.listSync()) f.uri.pathSegments.last]..sort();
    expect((names.length, names.first), (5, '2020-01-03.json'));
    expect(File('${kept.path}/${names.last}').readAsStringSync(), '{"a":1}');
  });

  test('the version is the same everywhere', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: $appVersion+'));
  });
}
