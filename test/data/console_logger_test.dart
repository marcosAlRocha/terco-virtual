import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/data/logging/console_logger.dart';
import 'package:terco_virtual/domain/logging/logger.dart';

void main() {
  test('respeita o nível mínimo', () {
    final levels = <LogLevel>[];
    final logger = ConsoleLogger(
      minLevel: LogLevel.warn,
      sink: (level, message, {error, stackTrace}) => levels.add(level),
    );

    logger
      ..info('ignorado')
      ..warn('aviso')
      ..error('falha');

    expect(levels, [LogLevel.warn, LogLevel.error]);
  });
}
