import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/bootstrap.dart';
import 'package:terco_virtual/data/logging/console_logger.dart';
import 'package:terco_virtual/domain/logging/logger.dart';
import 'package:terco_virtual/presentation/app.dart';

class _RecordingLogger implements Logger {
  final errors = <String>[];

  @override
  void info(String message) {}

  @override
  void warn(String message, {Object? error, StackTrace? stackTrace}) {}

  @override
  void error(String message, {Object? error, StackTrace? stackTrace}) =>
      errors.add(message);
}

void main() {
  testWidgets('navega entre Início e Configurações', (tester) async {
    await tester.pumpWidget(TercoApp(logger: ConsoleLogger()));
    expect(find.text('Início'), findsOneWidget);

    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    expect(find.text('Configurações'), findsWidgets);
    expect(find.byType(BackButton), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Início'), findsOneWidget);
  });

  test('erros do Flutter são registrados no logger', () {
    final logger = _RecordingLogger();
    final previous = FlutterError.onError;
    addTearDown(() => FlutterError.onError = previous);

    installGlobalErrorHandling(logger);
    FlutterError.onError!(FlutterErrorDetails(exception: Exception('boom')));

    expect(logger.errors, hasLength(1));
  });
}
