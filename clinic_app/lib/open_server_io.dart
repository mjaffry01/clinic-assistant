import 'dart:io';

/// Opens the Claude server that the setup put next to the app, unless it is already open. Its window starts minimised.
Future<void> openServer([File? file]) async {
  if (!Platform.isWindows) return;
  final exe = file ?? File('${File(Platform.resolvedExecutable).parent.path}\\server\\clinic_server.exe');
  if (!exe.existsSync()) return;
  final name = exe.uri.pathSegments.last;
  try {
    final open = await Process.run('tasklist', ['/FI', 'IMAGENAME eq $name', '/FO', 'CSV', '/NH']);
    if (open.exitCode != 0 || '${open.stdout}'.toLowerCase().contains(name.toLowerCase())) return;
    // Detached, so that the server writes to its own window and stays open when the app closes.
    await Process.start('cmd', ['/c', 'start', '', '/min', exe.path],
        workingDirectory: exe.parent.path, mode: ProcessStartMode.detached);
  } on ProcessException {
    // The app works without the server, and it can be opened from the Start menu.
  }
}
