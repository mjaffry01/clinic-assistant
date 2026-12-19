import 'dart:convert';
import 'dart:typed_data';

import 'package:clinic_app/app_state.dart';
import 'package:clinic_app/lock.dart';
import 'package:clinic_app/main.dart';
import 'package:clinic_app/pdf.dart';
import 'package:clinic_app/screens/preview.dart';
import 'package:clinic_app/seed.dart';
import 'package:clinic_app/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('each exercise has steps in both languages and one video', () {
    expect(moveVideos.keys, moveText.keys);
    expect({for (final (id, _) in moveVideos.values) id}, hasLength(9));
    for (final (id, _) in moveVideos.values) {
      expect(id, matches(RegExp(r'^[\w-]{11}$')));
    }
    for (final (en, hi) in moveText.values) {
      expect(en.length, greaterThan(80));
      expect(hi, matches(RegExp('[\u0900-\u097f]')));
    }
  });

  test('the video address can be tapped in the PDF, and nothing else can', () async {
    final png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==');
    PdfBlock block([String? link]) => PdfBlock(Uint8List.fromList(png), 690, 30, link: link);
    final pdf = latin1.decode(await buildPdf(header: [block()], body: [block(), block('https://youtu.be/fSKBk9u9tP8')]));
    expect('https://youtu.be/'.allMatches(pdf), hasLength(1));
    expect(pdf, allOf(contains('/Link'), contains('/URI')));
  });

  for (final width in const [1280.0, 390.0]) {
    testWidgets('steps and video reach the prescription, at ${width.toInt()} wide', (t) async {
      t.view
        ..physicalSize = Size(width, 900)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final app = AppState(MemoryStore());
      await app.load();
      await app.addSamples();
      app.patients['sample-3']!.language = 'Hindi';
      await t.pumpWidget(ClinicApp(state: app, lock: AppLock(MemoryStore())));
      Future<void> tap(String text) async {
        final f = find.text(text).first;
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await tap('Rahul Verma (sample)');
      await tap('Start visit');
      await tap('Vajrasana');
      expect(find.textContaining('Video on the prescription: youtu.be/fSKBk9u9tP8'), findsOneWidget);
      await tap('Preview prescription');
      expect(find.textContaining('kneel on a mat'), findsOneWidget);
      expect(find.textContaining('वज्रासन'), findsOneWidget);
      expect(t.widget<VideoLine>(find.byType(VideoLine)).link, 'https://youtu.be/fSKBk9u9tP8');
      expect(find.textContaining('go to a hospital at once'), findsOneWidget);
      await app.flush(app.openVisit('sample-3')!);
      await t.pumpAndSettle();
    });
  }
}
