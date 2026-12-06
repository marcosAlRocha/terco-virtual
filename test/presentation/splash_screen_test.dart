import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/presentation/screens/splash_screen.dart';

void main() {
  Widget app(Duration duration) => MaterialApp(
    home: SplashGate(
      duration: duration,
      child: const Scaffold(body: Text('conteúdo')),
    ),
  );

  testWidgets('mostra o splash pelo tempo mínimo e depois o app', (
    tester,
  ) async {
    await tester.pumpWidget(app(const Duration(seconds: 2)));

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('conteúdo'), findsNothing);

    await tester.pump(const Duration(milliseconds: 1900));
    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('conteúdo'), findsOneWidget);
  });

  testWidgets('um toque pula o splash', (tester) async {
    await tester.pumpWidget(app(const Duration(seconds: 5)));

    await tester.tap(find.byType(SplashScreen));
    await tester.pumpAndSettle();

    expect(find.text('conteúdo'), findsOneWidget);
  });

  testWidgets('duração zero não mostra splash', (tester) async {
    await tester.pumpWidget(app(Duration.zero));

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('conteúdo'), findsOneWidget);
  });

  testWidgets('o tempo padrão do splash é maior que 2 segundos', (_) async {
    expect(
      SplashGate.defaultDuration,
      greaterThanOrEqualTo(const Duration(seconds: 2)),
    );
  });
}
