import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:terco_virtual/data/about/package_info_app_info_provider.dart';
import 'package:terco_virtual/data/logging/console_logger.dart';
import 'package:terco_virtual/domain/logging/logger.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('lê a versão e o build do pacote', () async {
    PackageInfo.setMockInitialValues(
      appName: 'Terço Virtual',
      packageName: 'br.com.mrxatecnologia.tercovirtual',
      version: '3.4.5',
      buildNumber: '67',
      buildSignature: '',
    );
    final provider = PackageInfoAppInfoProvider(
      logger: ConsoleLogger(minLevel: LogLevel.error),
    );

    final info = await provider.load();

    expect(info.version, '3.4.5');
    expect(info.buildNumber, '67');
    expect(info.displayVersion, '3.4.5 (67)');
    expect(info.contactEmail, 'marcosar@gmail.com');
  });
}
