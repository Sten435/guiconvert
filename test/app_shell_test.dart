import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter95/flutter95.dart';
import 'package:guiconvert/app.dart';
import 'package:guiconvert/pages/home/page/home_page.dart';

void main() {
  testWidgets('provides dialog localizations and app text style', (tester) async {
    await tester.pumpWidget(const App());

    final homeContext = tester.element(find.byType(HomePage));
    final textStyle = DefaultTextStyle.of(homeContext).style;

    expect(
      Localizations.of<MaterialLocalizations>(
        homeContext,
        MaterialLocalizations,
      ),
      isNotNull,
    );
    expect(textStyle.color, Flutter95.textStyle.color);
    expect(textStyle.decoration, isNot(TextDecoration.underline));
  });
}
