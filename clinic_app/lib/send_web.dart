import 'dart:typed_data';

import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

/// Saves the PDF and opens the patient's chat. A web page cannot attach a file to WhatsApp.
Future<String> sendOnWhatsApp(Uint8List pdf, String file, String phone, String message) async {
  await Printing.sharePdf(bytes: pdf, filename: file);
  await launchUrl(Uri.https('wa.me', '/91$phone', {'text': message}));
  return 'The PDF was saved. Attach it in the WhatsApp chat with $phone, then press Send.';
}
