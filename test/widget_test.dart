// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tob/main.dart';

void main() {
  testWidgets('mostra o formulário e o resultado vazio', (tester) async {
    await tester.pumpWidget(const WeatherForecastApp());

    expect(find.byType(TextFormField), findsOneWidget);
    expect(find.byType(ElevatedButton), findsOneWidget);
    expect(find.text('--°C'), findsOneWidget);
  });
}
