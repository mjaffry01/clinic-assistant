import 'package:clinic_app/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('on Windows a Hindi dose line uses one font for letters and numbers', (t) async {
    await t.pumpWidget(MaterialApp(
        theme: appTheme(), home: const Scaffold(body: Text('अधिकतम 3 दिन', style: TextStyle(fontSize: 16)))));
    final line = t.widget<RichText>(find.byType(RichText));
    expect(line.text.style!.fontFamily, 'Nirmala UI');
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
}
