import 'dart:developer' as developer;

import 'package:terco_virtual/domain/logging/logger.dart';

/// Função que efetivamente escreve uma linha de log. Injetável para testes.
typedef LogSink = void Function(
  LogLevel level,
  String message, {
  Object? error,
  StackTrace? stackTrace,
});

/// [Logger] simples que escreve no console de desenvolvimento.
class ConsoleLogger implements Logger {
  ConsoleLogger({this.minLevel = LogLevel.info, LogSink? sink})
    : _sink = sink ?? _defaultSink;

  final LogLevel minLevel;
  final LogSink _sink;

  @override
  void info(String message) => _write(LogLevel.info, message);

  @override
  void warn(String message, {Object? error, StackTrace? stackTrace}) =>
      _write(LogLevel.warn, message, error: error, stackTrace: stackTrace);

  @override
  void error(String message, {Object? error, StackTrace? stackTrace}) =>
      _write(LogLevel.error, message, error: error, stackTrace: stackTrace);

  void _write(
    LogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (level.index < minLevel.index) return;
    _sink(level, message, error: error, stackTrace: stackTrace);
  }

  static void _defaultSink(
    LogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    developer.log(
      message,
      name: 'TercoVirtual',
      level: switch (level) {
        LogLevel.info => 800,
        LogLevel.warn => 900,
        LogLevel.error => 1000,
      },
      error: error,
      stackTrace: stackTrace,
    );
  }
}
