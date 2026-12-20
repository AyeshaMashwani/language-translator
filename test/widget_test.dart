import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:p011/main.dart';
import 'package:p011/services/app_settings.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    appSettings.themeMode.value = ThemeMode.light;
  });

  testWidgets('Translator page shows the English to Italian UI', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    expect(find.text('Language Translator'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Italian'), findsOneWidget);
    expect(find.text('Auto-translate'), findsOneWidget);
    expect(find.text('No translations yet'), findsOneWidget);
  });

  testWidgets('Swap button reverses the languages', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    double englishX() => tester.getTopLeft(find.text('English')).dx;
    double italianX() => tester.getTopLeft(find.text('Italian')).dx;

    expect(englishX() < italianX(), isTrue);

    await tester.tap(find.byTooltip('Swap languages'));
    await tester.pump();

    expect(italianX() < englishX(), isTrue);
  });

  testWidgets('Dark mode button switches the theme', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app().themeMode, ThemeMode.light);

    await tester.tap(find.byTooltip('Dark mode'));
    await tester.pump();

    expect(app().themeMode, ThemeMode.dark);
  });
}
