import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/domain/about/app_info.dart';
import 'package:terco_virtual/presentation/settings/settings_screen.dart';
import 'package:terco_virtual/presentation/theme/app_theme.dart';

import '../support/fake_speaker.dart';
import '../support/rosary_test_app.dart';

void main() {
  late List<String> clipboard;

  setUp(() {
    clipboard = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboard.add((call.arguments as Map)['text'] as String);
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  Future<void> open(
    WidgetTester tester, {
    AppInfoProvider provider = const FakeAppInfoProvider(),
  }) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final controller = buildSettings(FakeSpeaker());
    addTearDown(controller.dispose);
    await tester.runAsync(controller.start);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: SettingsScreen(controller: controller, appInfo: provider),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a tela de configurações tem o item "Sobre"', (tester) async {
    await open(tester);

    expect(find.text('Aplicativo'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Sobre'), findsOneWidget);
  });

  testWidgets('tocar em "Sobre" abre o modal com versão e e-mail', (
    tester,
  ) async {
    await open(tester);

    await tester.tap(find.widgetWithText(ListTile, 'Sobre'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Terço Virtual'), findsOneWidget);
    expect(find.text('Versão 1.2.3 (45)'), findsOneWidget);
    expect(find.text(AppInfo.defaultContactEmail), findsOneWidget);
    expect(find.text('marcosar@gmail.com'), findsOneWidget);
  });

  testWidgets('tocar no e-mail copia o endereço e avisa', (tester) async {
    await open(tester);
    await tester.tap(find.widgetWithText(ListTile, 'Sobre'));
    await tester.pumpAndSettle();
    expect(find.text('Toque para copiar o endereço'), findsOneWidget);

    await tester.tap(find.text('marcosar@gmail.com'));
    await tester.pumpAndSettle();

    expect(clipboard, ['marcosar@gmail.com']);
    expect(find.text('Endereço copiado'), findsOneWidget);
  });

  testWidgets('"Fechar" fecha o modal', (tester) async {
    await open(tester);
    await tester.tap(find.widgetWithText(ListTile, 'Sobre'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('sem número de build mostra só a versão', (tester) async {
    await open(
      tester,
      provider: const FakeAppInfoProvider(
        AppInfo(version: '2.0.0', buildNumber: ''),
      ),
    );
    await tester.tap(find.widgetWithText(ListTile, 'Sobre'));
    await tester.pumpAndSettle();

    expect(find.text('Versão 2.0.0'), findsOneWidget);
  });
}
