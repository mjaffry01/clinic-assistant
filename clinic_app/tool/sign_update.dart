// Makes the release key, and signs a setup file for the app's updates.
//   dart run tool/sign_update.dart key
//   dart run tool/sign_update.dart sign <setup.exe> <version> <notes file> <update.json to write>
// The key is in .clinic_release in the Windows user folder. Keep a copy somewhere safe, and never put it on GitHub.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' show sha256;
import 'package:cryptography/cryptography.dart' hide Sha256;

Future<void> main(List<String> args) async {
  final folder = Directory('${Platform.environment['USERPROFILE']}/.clinic_release');
  final file = File('${folder.path}/update_key.txt'), ed = Ed25519();
  if (args.first == 'key') {
    if (file.existsSync()) {
      stderr.writeln('There is already a key. Installed apps trust only that one, so it was not changed.');
    } else {
      folder.createSync();
      file.writeAsStringSync(base64.encode(await (await ed.newKeyPair()).extractPrivateKeyBytes()));
    }
  }
  final pair = await ed.newKeyPairFromSeed(base64.decode(file.readAsStringSync().trim()));
  final public = base64.encode((await pair.extractPublicKey()).bytes);
  if (args.first == 'key') return print(public);
  if (!File('lib/version.dart').readAsStringSync().contains("updateKey = '$public'")) {
    throw StateError('This key is not the one the app trusts.');
  }
  final [_, setup, version, notes, out] = args;
  final bytes = File(setup).readAsBytesSync();
  final payload = jsonEncode({
    'version': version,
    'file': File(setup).uri.pathSegments.last,
    'size': bytes.length,
    'sha256': sha256.convert(bytes).toString(),
    'notes': File(notes).readAsStringSync().trim(),
  });
  final signature = await ed.sign(utf8.encode(payload), keyPair: pair);
  File(out).writeAsStringSync(jsonEncode({'payload': payload, 'signature': base64.encode(signature.bytes)}));
  print('Signed $version');
}
