import 'dart:io';
import 'dart:typed_data';

import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the patient's WhatsApp chat with the PDF ready to paste. WhatsApp lets no other app attach a file or
/// press Send. Returns what the doctor does next.
Future<String> sendOnWhatsApp(Uint8List pdf, String file, String phone, String message) async {
  if (!Platform.isWindows) {
    await Printing.sharePdf(bytes: pdf, filename: file);
    return 'Choose WhatsApp, then the chat with $phone.';
  }
  final copy = await writeCopy(pdf, file);
  final r = await Process.run(
      'powershell', ['-NoProfile', '-NonInteractive', '-Command', r'Set-Clipboard -LiteralPath $env:CLINIC_PDF'],
      environment: {'CLINIC_PDF': copy.path});
  if (r.exitCode != 0) throw StateError('The PDF could not be copied.');
  final text = Uri.encodeComponent(message);
  var open = false;
  try {
    open = await launchUrl(Uri.parse('whatsapp://send?phone=91$phone&text=$text'));
  } catch (_) {}
  if (!open) await launchUrl(Uri.parse('https://wa.me/91$phone?text=$text'));
  return 'WhatsApp is opening at $phone, and the PDF is copied. Check the name on the chat, press Ctrl+V to attach it, then press Send.';
}

/// Keeps the locked PDF long enough to paste it. Copies from earlier days are deleted.
Future<File> writeCopy(Uint8List pdf, String file) async {
  final folder = await Directory('${Directory.systemTemp.path}${Platform.pathSeparator}clinic_app_prescriptions').create();
  await for (final old in folder.list()) {
    if (old is File && DateTime.now().difference(await old.lastModified()).inHours >= 24) {
      try {
        await old.delete();
      } catch (_) {}
    }
  }
  return File('${folder.path}${Platform.pathSeparator}$file').writeAsBytes(pdf);
}
