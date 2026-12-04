import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:terco_virtual/domain/logging/logger.dart';

/// Inicializa o app com tratamento global de erros.
///
/// Erros do framework e erros assíncronos não tratados são registrados no
/// [logger] e nunca derrubam o app.
void bootstrap({
  required Logger logger,
  required Widget Function() appBuilder,
}) {
  runZonedGuarded(
    () {
      WidgetsFlutterBinding.ensureInitialized();
      installGlobalErrorHandling(logger);
      runApp(appBuilder());
    },
    (error, stack) =>
        logger.error('Erro não tratado', error: error, stackTrace: stack),
  );
}

/// Encaminha erros do Flutter e da plataforma para o [logger].
void installGlobalErrorHandling(Logger logger) {
  FlutterError.onError = (details) {
    logger.error(
      'Erro do Flutter: ${details.exceptionAsString()}',
      error: details.exception,
      stackTrace: details.stack,
    );
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    logger.error('Erro da plataforma', error: error, stackTrace: stack);
    return true;
  };
}
