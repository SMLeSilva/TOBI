// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tob/app_texts.dart';
import 'package:tob/main.dart';
import 'package:tob/services/language_storage.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('mostra o formulário e o resultado vazio', (tester) async {
    await tester.pumpWidget(
      const WeatherForecastApp(initialLanguage: AppLanguage.en),
    );

    expect(find.byType(TextFormField), findsOneWidget);
    expect(find.byType(ElevatedButton), findsOneWidget);
    expect(find.text('--°C'), findsOneWidget);
  });

  testWidgets('troca o idioma e converte a data digitada', (tester) async {
    await tester.pumpWidget(
      const WeatherForecastApp(initialLanguage: AppLanguage.pt),
    );
    expect(find.text('Ver previsão'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '14052026');
    expect(find.text('14/05/2026'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pump();
    expect(find.text('Check Forecast'), findsOneWidget);
    expect(find.text('2026/05/14'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '202605');
    await tester.tap(find.text('PT'));
    await tester.pump();
    expect(find.text('2026/05'), findsNothing);
  });

  testWidgets('salva o idioma escolhido', (tester) async {
    await tester.pumpWidget(
      const WeatherForecastApp(initialLanguage: AppLanguage.en),
    );
    expect(await LanguageStorage().load(), isNull);

    await tester.tap(find.text('PT'));
    await tester.pump();
    expect(await LanguageStorage().load(), AppLanguage.pt);
  });

  testWidgets('usa duas colunas só em telas largas', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Future<(Rect, Rect)> layoutAt(double width) async {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(
        const WeatherForecastApp(initialLanguage: AppLanguage.pt),
      );
      await tester.pump();
      return (
        tester.getRect(find.byType(ElevatedButton)),
        tester.getRect(find.text('--°C')),
      );
    }

    final (phoneButton, phoneResult) = await layoutAt(390);
    expect(phoneButton.width, 350);
    expect(phoneResult.top, greaterThan(phoneButton.bottom));

    final (tabletButton, tabletResult) = await layoutAt(900);
    expect(tabletButton.width, 640);
    expect(tabletButton.center.dx, 450);
    expect(tabletResult.top, greaterThan(tabletButton.bottom));

    final (desktopButton, desktopResult) = await layoutAt(1920);
    expect(desktopButton.width, 530);
    expect(desktopResult.left, greaterThan(desktopButton.right));
  });

  test('detecta o idioma do sistema', () {
    expect(AppLanguage.fromLocale(const Locale('pt', 'BR')), AppLanguage.pt);
    expect(AppLanguage.fromLocale(const Locale('en', 'US')), AppLanguage.en);
    expect(AppLanguage.fromLocale(const Locale('es')), AppLanguage.en);
  });

  test('valida datas e formata números em cada idioma', () {
    final pt = AppTexts.of(AppLanguage.pt);
    final en = AppTexts.of(AppLanguage.en);

    expect(pt.parseDate('14/05/2026'), DateTime(2026, 5, 14));
    expect(en.parseDate('2026/05/14'), DateTime(2026, 5, 14));
    expect(pt.parseDate('31/02/2026'), isNull);
    expect(pt.parseDate('2026/05/14'), isNull);
    expect(pt.formatNumber(23.45), '23,4');
    expect(en.formatNumber(-1.26), '-1.3');
  });
}
