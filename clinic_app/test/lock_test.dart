import 'package:clinic_app/app_state.dart';
import 'package:clinic_app/lock.dart';
import 'package:clinic_app/main.dart';
import 'package:clinic_app/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const pin = '482915', code = 'ABCD-EFGH-JKLM-NPQR';

void main() {
  var time = DateTime(2026, 12, 19, 9);
  late MemoryStore store;
  AppLock make() => AppLock(store, now: () => time, iterations: 10);
  setUp(() {
    store = MemoryStore();
    time = DateTime(2026, 12, 19, 9);
  });

  test('weak PINs are refused', () {
    for (final p in ['', '1234', '123456', '654321', '000000', '48291a']) {
      expect(AppLock.pinProblem(p), isNotNull, reason: p);
    }
    expect(AppLock.pinProblem(pin), isNull);
  });

  test('a reopened app is locked, and only the right PIN opens it', () async {
    await make().setPin(pin, code);
    final saved = (await store.all('setup'))['lock'].toString();
    expect(saved.contains(pin) || saved.contains('ABCD'), isFalse, reason: 'secrets are never stored as text');

    final lock = make();
    await lock.load();
    expect(lock.locked, isTrue);
    expect(await lock.unlock('111222'), UnlockResult.wrong);
    expect(lock.locked, isTrue);
    expect(await lock.unlock(pin), UnlockResult.ok);
    expect(lock.locked, isFalse);
  });

  test('wrong tries cause a growing wait that a restart does not skip', () async {
    final lock = make();
    await lock.setPin(pin, code);
    for (var i = 0; i < AppLock.freeTries; i++) {
      expect(await lock.checkPin('111222'), UnlockResult.wrong);
    }
    expect(lock.waitLeft, const Duration(seconds: 30));
    expect(await lock.checkPin(pin), UnlockResult.wait);
    final again = make();
    await again.load();
    expect(await again.unlock(pin), UnlockResult.wait);
    expect(await again.checkRecovery(code), UnlockResult.wait);
    time = time.add(const Duration(seconds: 31));
    expect(await again.checkPin('111222'), UnlockResult.wrong);
    expect(again.waitLeft, const Duration(seconds: 60));
    time = time.add(const Duration(seconds: 61));
    expect(await again.unlock(pin), UnlockResult.ok);
    expect(again.waitLeft, Duration.zero);
  });

  test('the recovery code works however it is typed', () async {
    final lock = make();
    await lock.setPin(pin, code);
    expect(await lock.checkRecovery('abcd efgh jklm npqr'), UnlockResult.ok);
    expect(await lock.checkRecovery('ABCD-EFGH-JKLM-NPQS'), UnlockResult.wrong);
    expect(AppLock.newRecoveryCode(), matches(r'^([A-Z2-9]{4}-){3}[A-Z2-9]{4}$'));
  });

  test('it locks after 5 idle minutes, and the first touch after that does not reopen it', () async {
    final lock = make();
    await lock.setPin(pin, code);
    time = time.add(const Duration(minutes: 4));
    lock.used();
    time = time.add(const Duration(minutes: 4));
    lock.checkIdle();
    expect(lock.locked, isFalse);
    time = time.add(const Duration(minutes: 1));
    lock.used();
    expect(lock.locked, isTrue);
  });

  testWidgets('a locked app takes the PIN from the keyboard without a click', (t) async {
    final app = AppState(store);
    await app.load();
    await make().setPin(pin, code);
    final lock = make();
    await lock.load();
    await t.pumpWidget(ClinicApp(state: app, lock: lock));
    await t.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      expect(lock.locked, isTrue);
      expect(t.testTextInput.hasAnyClients, isTrue, reason: 'the PIN box has the focus');
      t.testTextInput.enterText(pin);
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      expect(lock.locked, isFalse);
      lock.lockNow(); // and again when locked while in use
      await t.pumpAndSettle();
    }
  });

  testWidgets('set a PIN, lock over an open screen, forget it, recover', (t) async {
    t.view
      ..physicalSize = const Size(1280, 1600)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final app = AppState(store), lock = make();
    await app.load();
    await t.pumpWidget(ClinicApp(state: app, lock: lock));

    Future<void> tap(String text) async {
      await t.ensureVisible(find.text(text).last);
      await t.tap(find.text(text).last);
      await t.pumpAndSettle();
    }

    Future<void> choose(String p) async {
      final boxes = find.byType(TextField);
      final n = boxes.evaluate().length;
      await t.enterText(boxes.at(n - 2), p);
      await t.enterText(boxes.at(n - 1), p);
      await tap('Next');
    }

    await tap('Settings');
    await tap('Set a PIN');
    await choose(pin);
    final shown = t.widget<SelectableText>(find.byType(SelectableText)).data!;
    expect(lock.enabled, isFalse, reason: 'not saved until the code is written down');
    await tap('I have written it down');
    expect(lock.enabled, isTrue);

    expect(find.text('Lock now').hitTestable(), findsOneWidget);
    await tap('Lock now');
    expect(find.text('Clinic assistant is locked'), findsOneWidget);
    expect(find.text('Lock now').hitTestable(), findsNothing);

    await t.enterText(find.byType(TextField).last, '111222');
    await tap('Unlock');
    expect(find.textContaining('not right'), findsOneWidget);

    await tap('I forgot my PIN');
    await t.enterText(find.byType(TextField).last, shown);
    await tap('Continue');
    await choose('739204');
    expect(lock.locked, isTrue);
    await tap('I have written it down');
    expect(lock.locked, isFalse);
    expect(find.text('Lock now').hitTestable(), findsOneWidget, reason: 'back where the doctor was');
    expect(await lock.checkPin('739204'), UnlockResult.ok);
    expect(await lock.checkPin(pin), UnlockResult.wrong);
  });
}
