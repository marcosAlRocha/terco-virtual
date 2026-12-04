import 'package:terco_virtual/domain/settings/app_settings.dart';

/// Guarda as preferências do usuário no aparelho.
///
/// Contrato: nunca lança. Se não conseguir ler, devolve os padrões; se não
/// conseguir gravar, registra o erro e segue (o app continua funcionando).
abstract interface class SettingsRepository {
  /// Lê as preferências; valores ausentes ou inválidos viram o padrão.
  Future<AppSettings> load();

  Future<void> save(AppSettings settings);
}
