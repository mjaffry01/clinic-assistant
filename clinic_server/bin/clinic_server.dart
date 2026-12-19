import 'dart:io';
import 'dart:math';

import 'package:clinic_server/server.dart';

/// Run with --new-key to replace the saved Claude key.
/// The key and the access code are kept in the user's own folder, away from the app and this project.
Future<void> main(List<String> args) async {
  final home = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME']!;
  final folder = Directory('$home/.clinic_server')..createSync();
  final keyFile = File('${folder.path}/claude_key.txt'), codeFile = File('${folder.path}/access_code.txt');
  String? read(File f) {
    final x = f.existsSync() ? f.readAsStringSync().trim() : '';
    return x.isEmpty ? null : x;
  }

  print('Clinic assistant server\n');
  final canAsk = _canAsk();
  final code = read(codeFile) ?? _newCode();
  codeFile.writeAsStringSync(code);
  var key = args.contains('--new-key') ? null : read(keyFile);
  var server = ClinicServer(accessCode: code, claudeKey: key);
  String? problem;
  while (true) {
    if (key == null && canAsk) key = _askKey();
    server = ClinicServer(accessCode: code, claudeKey: key);
    if (key == null) break;
    print('Checking the Claude key...');
    problem = await server.checkKey();
    if (problem != ClinicServer.rejected) {
      keyFile.writeAsStringSync(key);
      break;
    }
    print('$problem\n');
    if (!canAsk) break;
    key = null;
  }
  print(key == null
      ? 'No Claude key is saved, so the assistant cannot answer yet. Close this window and open it again to enter one.\n'
      : '${problem ?? 'The Claude key works.'}\n');

  try {
    await server.start();
  } on SocketException {
    print('The server could not start. It may already be open in another window.');
    if (canAsk) {
      print('Press Enter to close.');
      stdin.readLineSync();
    }
    exit(1);
  }
  print('Running on this computer only. Keep this window open while you use the assistant.\n');
  print('In the clinic app, open Settings, then Assistant, and enter:');
  print('  Server address: http://127.0.0.1:${server.port}');
  print('  Access code:    $code\n');
}

/// Whether someone can type here, with the typing hidden.
bool _canAsk() {
  try {
    stdin.echoMode = stdin.echoMode;
    return true;
  } on StdinException {
    return false;
  }
}

String _newCode() {
  const letters = 'abcdefghjkmnpqrstuvwxyz23456789';
  final random = Random.secure();
  return [for (var i = 0; i < 24; i++) letters[random.nextInt(letters.length)]].join();
}

String? _askKey() {
  print('Paste your Claude API key and press Enter. It will not be shown.');
  print('To skip this for now, just press Enter.');
  stdin.echoMode = false;
  try {
    while (true) {
      final x = (stdin.readLineSync() ?? '').trim();
      if (x.isEmpty) return null;
      if (RegExp(r'^sk-ant-[\w-]{20,}$').hasMatch(x)) {
        return x;
      }
      print('That does not look like a Claude API key, which starts with sk-ant-. Try again.');
    }
  } finally {
    stdin.echoMode = true;
  }
}
