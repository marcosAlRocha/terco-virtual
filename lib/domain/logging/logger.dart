/// Níveis de severidade suportados pelo [Logger].
enum LogLevel { info, warn, error }

/// Contrato de logging usado por todas as camadas.
///
/// Fica em `domain` para que o núcleo possa registrar eventos sem conhecer
/// a implementação concreta (console, arquivo, etc.).
abstract interface class Logger {
  void info(String message);

  void warn(String message, {Object? error, StackTrace? stackTrace});

  void error(String message, {Object? error, StackTrace? stackTrace});
}
