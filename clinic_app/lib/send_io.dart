import 'dart:io';
import 'dart:typed_data';

import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import 'attach_io.dart';

/// Opens the patient's WhatsApp chat and pastes the PDF into it. The doctor checks the chat and presses Send.
/// Returns what the doctor does next.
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
  if (!open) {
    await launchUrl(Uri.parse('https://wa.me/91$phone?text=$text'));
    return 'WhatsApp is opening in the browser at $phone, and the PDF is copied. Check the name on the chat, press Ctrl+V to attach it, then press Send.';
  }
  return await pasteIntoChat(message)
      ? 'The PDF is in the WhatsApp chat with $phone. Check the name on the chat, then press Send. If you do not see the PDF, press Ctrl+V there.'
      : 'The PDF is not attached yet. If WhatsApp shows the chat with $phone, click its message box, press Ctrl+V, then press Send. If WhatsApp says the number is not on WhatsApp, check the number on the patient\'s record.';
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
