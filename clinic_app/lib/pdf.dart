import 'dart:math';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'pdf_lock.dart';

/// Width of the printed area on screen, in logical pixels. It fits A4 at 96 dpi.
const paperWidth = 690.0;
const _scale = 0.75; // 96 dpi pixels to 72 dpi points

class PdfBlock {
  final Uint8List png;
  final double width, height;

  /// Opened when the block is tapped in the PDF.
  final String? link;
  PdfBlock(this.png, this.width, this.height, {this.link});
}

/// Lays the blocks out on A4. [header] repeats on every page, so a loose second
/// page still shows the doctor, the registration number and the patient.
/// With a [password], the PDF opens only after it is typed.
Future<Uint8List> buildPdf({required List<PdfBlock> header, required List<PdfBlock> body, String password = ''}) {
  const margin = 36.0;
  final headerHeight = header.fold(0.0, (h, b) => h + b.height * _scale);
  // A single very long block is shrunk to fit one page rather than cut.
  final room = PdfPageFormat.a4.height - 2 * margin - headerHeight - 24;
  pw.Widget picture(PdfBlock b, [double maxHeight = double.infinity]) {
    final shrink = min(1.0, maxHeight / (b.height * _scale));
    final image = pw.Image(pw.MemoryImage(b.png), width: b.width * _scale * shrink, height: b.height * _scale * shrink);
    return b.link == null ? image : pw.UrlLink(destination: b.link!, child: image);
  }

  final doc = pw.Document();
  if (password.isNotEmpty) doc.document.encryption = PdfLock(doc.document, password);
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: pw.EdgeInsets.symmetric(
        vertical: margin, horizontal: (PdfPageFormat.a4.width - paperWidth * _scale) / 2 - 0.01),
    header: (_) =>
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [for (final b in header) picture(b)]),
    footer: (c) => c.pagesCount < 2
        ? pw.SizedBox()
        : pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text('Page ${c.pageNumber} of ${c.pagesCount}', style: const pw.TextStyle(fontSize: 9))),
    build: (_) => [for (final b in body) picture(b, room)],
  ));
  return doc.save();
}
