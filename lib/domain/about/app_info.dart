/// Dados do app exibidos no "Sobre".
class AppInfo {
  const AppInfo({
    required this.version,
    required this.buildNumber,
    this.contactEmail = defaultContactEmail,
  });

  /// Contato exibido no "Sobre".
  static const defaultContactEmail = 'marcosar@gmail.com';

  /// Versão semântica, ex.: `1.0.0`.
  final String version;

  /// Número de build (versionCode no Android); pode ser vazio.
  final String buildNumber;

  final String contactEmail;

  /// Ex.: `1.0.0 (1)`; sem build, só a versão.
  String get displayVersion =>
      buildNumber.isEmpty ? version : '$version ($buildNumber)';
}

/// Fonte dos dados do app (no app real, o pacote instalado).
abstract interface class AppInfoProvider {
  Future<AppInfo> load();
}
