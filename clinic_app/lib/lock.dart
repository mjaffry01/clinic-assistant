import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/widgets.dart';

import 'store.dart';

enum UnlockResult { ok, wrong, wait }

/// The PIN lock. It hides the app from someone who picks up the device. It does
/// NOT protect the saved records themselves, because they are not encrypted yet.
class AppLock extends ChangeNotifier {
  final RecordStore store;
  final DateTime Function() now;

  /// Work done per guess. Stored with the PIN, so it can be raised later.
  final int iterations;
  static const idleLimit = Duration(minutes: 5);
  static const freeTries = 5;

  AppLock(this.store, {this.now = DateTime.now, this.iterations = 100000});

  Map<String, dynamic>? _saved;
  bool _locked = false;
  late DateTime _lastUse = now();

  bool get enabled => _saved != null;
  bool get locked => _locked;

  /// How long to wait before the next guess. Kept on disk, so restarting does not skip it.
  Duration get waitLeft {
    final until = DateTime.tryParse(_saved?['waitUntil'] ?? '');
    final left = until?.difference(now()) ?? Duration.zero;
    return left.isNegative ? Duration.zero : left;
  }

  Future<void> load() async {
    _saved = (await store.all('setup'))['lock'];
    _locked = enabled;
    notifyListeners();
  }

  void lockNow() {
    if (!enabled || _locked) return;
    _locked = true;
    notifyListeners();
  }

  /// Locks if the app was idle too long. It uses the clock, so time asleep counts.
  void checkIdle() {
    if (now().difference(_lastUse) >= idleLimit) lockNow();
  }

  void used() {
    checkIdle();
    _lastUse = now();
  }

  /// Why a PIN is not acceptable, or null.
  static String? pinProblem(String pin) {
    if (!RegExp(r'^\d{6}$').hasMatch(pin)) return 'Use exactly 6 digits.';
    if (pin.split('').toSet().length == 1 || '01234567890'.contains(pin) || '09876543210'.contains(pin)) {
      return 'This PIN is too easy to guess.';
    }
    return null;
  }

  static String newRecoveryCode() {
    const letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // no I, O, 0 or 1
    final r = Random.secure();
    return [for (var i = 0; i < 4; i++) [for (var j = 0; j < 4; j++) letters[r.nextInt(letters.length)]].join()]
        .join('-');
  }

  static String _tidy(String code) => code.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

  static Future<List<int>> _hash(String secret, List<int> salt, int iterations) async {
    final key = await Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: iterations, bits: 256)
        .deriveKey(secretKey: SecretKey(utf8.encode(secret)), nonce: salt);
    return key.extractBytes();
  }

  Future<Map<String, dynamic>> _record(String secret) async {
    final r = Random.secure();
    final salt = List.generate(16, (_) => r.nextInt(256));
    return {
      'salt': base64Encode(salt),
      'hash': base64Encode(await _hash(secret, salt, iterations)),
      'iterations': iterations,
    };
  }

  Future<bool> _matches(String part, String secret) async {
    final j = Map<String, dynamic>.from(_saved![part]);
    final want = base64Decode(j['hash']);
    final got = await _hash(secret, base64Decode(j['salt']), j['iterations']);
    var diff = want.length ^ got.length;
    for (var i = 0; i < min(want.length, got.length); i++) {
      diff |= want[i] ^ got[i];
    }
    return diff == 0;
  }

  /// Sets or replaces the PIN. Throws if it could not be saved, and then nothing changes.
  Future<void> setPin(String pin, String recoveryCode) async {
    assert(pinProblem(pin) == null);
    final next = {'pin': await _record(pin), 'recovery': await _record(_tidy(recoveryCode)), 'wrong': 0};
    await store.put('setup', 'lock', next);
    _saved = next;
    _locked = false;
    _lastUse = now();
    notifyListeners();
  }

  Future<void> turnOff() async {
    await store.remove('setup', 'lock');
    _saved = null;
    _locked = false;
    notifyListeners();
  }

  Future<UnlockResult> checkPin(String pin) => _check('pin', pin);
  Future<UnlockResult> checkRecovery(String code) => _check('recovery', _tidy(code));

  bool _checking = false;

  /// Guesses at the PIN and the recovery code share one count.
  Future<UnlockResult> _check(String part, String secret) async {
    if (_checking || waitLeft > Duration.zero) return UnlockResult.wait;
    _checking = true;
    try {
      final ok = await _matches(part, secret);
      final wrong = ok ? 0 : (_saved!['wrong'] as int? ?? 0) + 1;
      final next = {..._saved!, 'wrong': wrong}..remove('waitUntil');
      if (wrong >= freeTries) {
        final seconds = min(30 * (1 << min(wrong - freeTries, 6)), 900); // 30 seconds, doubling, at most 15 minutes
        next['waitUntil'] = now().add(Duration(seconds: seconds)).toIso8601String();
      }
      _saved = next;
      try {
        await store.put('setup', 'lock', next);
      } catch (e) {
        debugPrint('Could not save the PIN try count: ${e.runtimeType}');
      }
      notifyListeners();
      return ok ? UnlockResult.ok : UnlockResult.wrong;
    } finally {
      _checking = false;
    }
  }

  Future<UnlockResult> unlock(String pin) async {
    final r = await checkPin(pin);
    if (r == UnlockResult.ok) {
      _locked = false;
      _lastUse = now();
      notifyListeners();
    }
    return r;
  }
}

class LockScope extends InheritedNotifier<AppLock> {
  const LockScope({super.key, required AppLock lock, required super.child}) : super(notifier: lock);
  static AppLock read(BuildContext context) => context.getInheritedWidgetOfExactType<LockScope>()!.notifier!;
  static AppLock of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<LockScope>()!.notifier!;
}
