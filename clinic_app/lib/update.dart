import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;
import 'package:cryptography/cryptography.dart' hide Sha256;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'version.dart';

/// A newer version, as described in a file that the release key signed.
class Update {
  final String version, file, hash, notes;
  final int size;
  const Update(this.version, this.file, this.hash, this.size, this.notes);

  /// Where the setup file is. Only the name comes from outside.
  Uri get address => Uri.parse('$releases/download/v$version/$file');
}

class UpdateProblem implements Exception {
  final String message;
  const UpdateProblem(this.message);
}

/// Reads update.json: {"payload": the details as text, "signature": made with the release key}.
Future<Update> readUpdate(String text, {String key = updateKey}) async {
  try {
    final j = jsonDecode(text) as Map, payload = j['payload'] as String;
    final good = await Ed25519().verify(utf8.encode(payload),
        signature: Signature(base64.decode(j['signature'] as String),
            publicKey: SimplePublicKey(base64.decode(key), type: KeyPairType.ed25519)));
    if (!good) throw const FormatException();
    final p = jsonDecode(payload) as Map;
    final version = p['version'] as String, file = p['file'] as String;
    if (!RegExp(r'^\d+\.\d+\.\d+$').hasMatch(version) || !RegExp(r'^[\w.-]+\.exe$').hasMatch(file)) {
      throw const FormatException();
    }
    return Update(version, file, p['sha256'] as String, p['size'] as int, p['notes'] as String);
  } catch (_) {
    throw const UpdateProblem('The update on the internet was not signed by us, so it was ignored.');
  }
}

/// Whether version [a] is later than [b]. An older one is never offered.
bool newer(String a, String b) {
  final x = a.split('.').map(int.parse).toList(), y = b.split('.').map(int.parse).toList();
  for (var i = 0; i < 3; i++) {
    if (x[i] != y[i]) return x[i] > y[i];
  }
  return false;
}

/// Looks for a new version, fetches it and starts its setup. It sends nothing about the clinic or the patients.
class Updater extends ChangeNotifier {
  final http.Client _web;
  final String key, current;

  /// Keeps a copy of the records, starts the setup and closes the app.
  final Future<void> Function(Uint8List setup, Update update) install;
  Updater(this.install, {http.Client? web, this.key = updateKey, this.current = appVersion}) : _web = web ?? http.Client();

  Update? found;
  String? message;

  /// How much is downloaded, from 0 to 1, while updating.
  double? progress;
  var checking = false, later = false;

  void start() {
    unawaited(check(quiet: true));
    Timer.periodic(const Duration(hours: 6), (_) => check(quiet: true));
  }

  /// [quiet] says nothing when there is no internet.
  Future<void> check({bool quiet = false}) async {
    if (checking || progress != null) return;
    checking = true;
    message = null;
    notifyListeners();
    try {
      final r = await _web.get(Uri.parse('$releases/latest/download/update.json')).timeout(const Duration(seconds: 20));
      if (r.statusCode != 200) throw const UpdateProblem('No update information was found.');
      final u = await readUpdate(utf8.decode(r.bodyBytes), key: key);
      found = newer(u.version, current) ? u : null;
      if (found != null && !quiet) later = false;
      if (found == null && !quiet) message = 'This is the latest version.';
    } catch (e) {
      debugPrint('Update check failed: ${e.runtimeType}');
      if (!quiet) message = e is UpdateProblem ? e.message : 'Could not check. Is the internet connected?';
    }
    checking = false;
    notifyListeners();
  }

  void postpone() {
    later = true;
    notifyListeners();
  }

  Future<void> update() async {
    final u = found;
    if (u == null || progress != null) return;
    progress = 0;
    message = null;
    notifyListeners();
    try {
      final r = await _web.send(http.Request('GET', u.address)).timeout(const Duration(seconds: 30));
      if (r.statusCode != 200) throw const UpdateProblem('The new version could not be downloaded.');
      final got = BytesBuilder(copy: false);
      await for (final part in r.stream.timeout(const Duration(seconds: 30))) {
        got.add(part);
        if (got.length > u.size) break;
        progress = got.length / u.size;
        notifyListeners();
      }
      final setup = got.takeBytes();
      if (setup.length != u.size || sha256.convert(setup).toString() != u.hash) {
        throw const UpdateProblem('The downloaded file was damaged or changed, so it was not opened.');
      }
      await install(setup, u);
    } catch (e) {
      debugPrint('Update failed: ${e.runtimeType}');
      message = e is UpdateProblem ? e.message : 'The update did not work. Nothing was changed. Please try again later.';
    }
    progress = null;
    notifyListeners();
  }
}
