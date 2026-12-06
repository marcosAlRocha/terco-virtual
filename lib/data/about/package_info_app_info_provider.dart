import 'package:package_info_plus/package_info_plus.dart';
import 'package:terco_virtual/domain/about/app_info.dart';
import 'package:terco_virtual/domain/logging/logger.dart';

/// Lê a versão do pacote instalado (a mesma do `pubspec.yaml`).
///
/// Nunca lança: se a leitura falhar, registra no log e devolve uma versão
/// "desconhecida", para o "Sobre" continuar abrindo.
class PackageInfoAppInfoProvider implements AppInfoProvider {
  PackageInfoAppInfoProvider({required this._logger});

  final Logger _logger;

  @override
  Future<AppInfo> load() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return AppInfo(version: info.version, buildNumber: info.buildNumber);
    } catch (error, stack) {
      _logger.error(
        'Não foi possível ler a versão do app',
        error: error,
        stackTrace: stack,
      );
      return const AppInfo(version: 'desconhecida', buildNumber: '');
    }
  }
}
