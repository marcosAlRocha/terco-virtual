import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/application/settings_controller.dart';
import 'package:terco_virtual/domain/settings/app_settings.dart';
import 'package:terco_virtual/domain/settings/playback_mode.dart';
import 'package:terco_virtual/domain/settings/voice_choice.dart';
import 'package:terco_virtual/domain/speech/voice.dart';
import 'package:terco_virtual/presentation/settings/settings_screen.dart';
import 'package:terco_virtual/presentation/theme/app_theme.dart';

import '../support/fake_speaker.dart';
import '../support/rosary_test_app.dart';

void main() {
  const ptBrLocal = Voice(name: 'pt-br-local', locale: 'pt-BR');
  const ptBrNet = Voice(
    name: 'pt-br-net',
    locale: 'pt-BR',
    requiresNetwork: true,
  );
  const ptPt = Voice(name: 'pt-pt-local', locale: 'pt-PT');
  const english = Voice(name: 'en-local', locale: 'en-US');

  late FakeSpeaker speaker;
  late InMemorySettingsRepository repository;
  late SettingsController controller;

  Future<void> open(
    WidgetTester tester, {
    List<Voice> voices = const [english, ptBrNet, ptPt, ptBrLocal],
    AppSettings stored = const AppSettings(),
  }) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    speaker = FakeSpeaker(voices: voices);
    repository = InMemorySettingsRepository(stored);
    controller = buildSettings(speaker, repository: repository);
    addTearDown(controller.dispose);
    await tester.runAsync(controller.start);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: SettingsScreen(
          controller: controller,
          appInfo: const FakeAppInfoProvider(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('mostra as seções, a voz automática e só as vozes em português', (
    tester,
  ) async {
    await open(tester);

    expect(find.text('Configurações'), findsOneWidget);
    expect(find.text('Voz'), findsOneWidget);
    expect(find.text('Velocidade da fala'), findsOneWidget);
    expect(find.text('Reprodução'), findsOneWidget);
    expect(find.text('Automática (recomendada)'), findsOneWidget);
    expect(find.text('Usa: Português (Brasil) · Voz 1'), findsOneWidget);
    expect(find.text('Padrão do aparelho'), findsOneWidget);
    expect(find.text('Português (Brasil) · Voz 1'), findsOneWidget);
    expect(find.text('Funciona offline · pt-br-local'), findsOneWidget);
    expect(find.textContaining('pt-br-net'), findsNothing);
    expect(find.textContaining('Precisa de internet'), findsNothing);
    expect(find.text('Português (Portugal) · Voz 1'), findsOneWidget);
    expect(find.textContaining('en-US'), findsNothing);
  });

  testWidgets('destaca as vozes pt-BR com uma estrela', (tester) async {
    await open(tester);

    // Só a voz pt-BR local tem estrela (a de rede some; a de Portugal não tem).
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);
  });

  testWidgets('a opção automática começa selecionada', (tester) async {
    await open(tester);

    final automatic = tester.widget<ListTile>(
      find.widgetWithText(ListTile, 'Automática (recomendada)'),
    );

    expect(automatic.selected, isTrue);
  });

  testWidgets('"mostrar todos os idiomas" inclui as outras vozes', (
    tester,
  ) async {
    await open(tester);

    await tester.tap(find.text('Mostrar vozes de todos os idiomas'));
    await tester.pumpAndSettle();

    expect(find.text('en-US · Voz 1'), findsOneWidget);
  });

  testWidgets('escolher uma voz aplica, salva e fala a amostra', (
    tester,
  ) async {
    await open(tester);

    await tester.tap(find.text('Português (Portugal) · Voz 1'));
    await tester.pumpAndSettle();

    expect(speaker.voice, ptPt);
    expect(repository.stored.voiceChoice, const SpecificVoice(ptPt));
    expect(speaker.spoken, [SettingsController.sampleText]);
    final tile = tester.widget<ListTile>(
      find.widgetWithText(ListTile, 'Português (Portugal) · Voz 1'),
    );
    expect(tile.selected, isTrue);
  });

  testWidgets('escolher o padrão do aparelho', (tester) async {
    await open(tester);

    await tester.tap(find.text('Padrão do aparelho'));
    await tester.pumpAndSettle();

    expect(speaker.voice, isNull);
    expect(repository.stored.voiceChoice, const DeviceDefaultVoice());
  });

  testWidgets('abre com a voz salva marcada', (tester) async {
    await open(
      tester,
      stored: const AppSettings(voiceChoice: SpecificVoice(ptPt)),
    );

    final tile = tester.widget<ListTile>(
      find.widgetWithText(ListTile, 'Português (Portugal) · Voz 1'),
    );
    final automatic = tester.widget<ListTile>(
      find.widgetWithText(ListTile, 'Automática (recomendada)'),
    );

    expect(tile.selected, isTrue);
    expect(automatic.selected, isFalse);
  });

  testWidgets('sem voz em português, avisa e a automática usa a padrão', (
    tester,
  ) async {
    await open(tester, voices: const [english]);

    expect(
      find.text('Nenhuma voz em português encontrada neste aparelho.'),
      findsOneWidget,
    );
    expect(
      find.text('Nenhuma voz em português: usa a padrão do aparelho'),
      findsOneWidget,
    );
  });

  group('velocidade', () {
    testWidgets('mostra a velocidade atual e o botão de amostra', (
      tester,
    ) async {
      await open(tester);

      expect(find.text('Normal · 0,50'), findsOneWidget);
      expect(find.text('Lenta'), findsOneWidget);
      expect(find.text('Rápida'), findsOneWidget);
    });

    testWidgets('arrastar o controle muda, salva e fala a amostra', (
      tester,
    ) async {
      await open(tester);

      await tester.drag(find.byType(Slider).first, const Offset(150, 0));
      await tester.pumpAndSettle();

      expect(controller.settings.rate, greaterThan(0.5));
      expect(speaker.rate, controller.settings.rate);
      expect(repository.stored.rate, controller.settings.rate);
      expect(speaker.spoken, [SettingsController.sampleText]);
      expect(find.textContaining('Rápida ·'), findsOneWidget);
    });

    testWidgets('"Ouvir amostra" fala a frase de exemplo', (tester) async {
      await open(tester);

      await tester.tap(find.text('Ouvir amostra'));
      await tester.pumpAndSettle();

      expect(speaker.spoken, [SettingsController.sampleText]);
    });

    testWidgets('velocidade salva aparece ao abrir', (tester) async {
      await open(tester, stored: const AppSettings(rate: 0.3));

      expect(find.text('Lenta · 0,30'), findsOneWidget);
    });
  });

  group('reprodução', () {
    testWidgets('começa automática, com o controle de pausa', (tester) async {
      await open(tester);

      expect(find.textContaining('avança sozinho'), findsOneWidget);
      expect(find.text('Pausa entre orações: 1,2 s'), findsOneWidget);
      expect(find.textContaining('Você avança os passos'), findsNothing);
    });

    testWidgets('manual salvo mostra a descrição, sem o controle de pausa', (
      tester,
    ) async {
      await open(tester, stored: const AppSettings(mode: PlaybackMode.manual));

      expect(find.textContaining('Você avança os passos'), findsOneWidget);
      expect(find.textContaining('Pausa entre orações'), findsNothing);
    });

    testWidgets('trocar para automática salva e mostra a pausa', (
      tester,
    ) async {
      await open(tester, stored: const AppSettings(mode: PlaybackMode.manual));

      await tester.tap(find.text('Automática'));
      await tester.pumpAndSettle();

      expect(repository.stored.mode, PlaybackMode.automatic);
      expect(controller.autoAdvance, isTrue);
      expect(find.textContaining('avança sozinho'), findsOneWidget);
      expect(find.text('Pausa entre orações: 1,2 s'), findsOneWidget);
    });

    testWidgets('arrastar a pausa muda e salva', (tester) async {
      await open(
        tester,
        stored: const AppSettings(mode: PlaybackMode.automatic),
      );

      await tester.drag(find.byType(Slider).last, const Offset(100, 0));
      await tester.pumpAndSettle();

      expect(
        controller.settings.pauseBetweenPrayers,
        greaterThan(const Duration(milliseconds: 1200)),
      );
      expect(
        repository.stored.pauseBetweenPrayers,
        controller.settings.pauseBetweenPrayers,
      );
    });

    testWidgets('voltar para manual esconde a pausa', (tester) async {
      await open(
        tester,
        stored: const AppSettings(mode: PlaybackMode.automatic),
      );

      await tester.tap(find.text('Manual'));
      await tester.pumpAndSettle();

      expect(repository.stored.mode, PlaybackMode.manual);
      expect(find.textContaining('Pausa entre orações'), findsNothing);
    });
  });

  testWidgets('"Restaurar padrões" volta tudo e avisa', (tester) async {
    await open(
      tester,
      stored: const AppSettings(
        voiceChoice: SpecificVoice(ptPt),
        rate: 0.8,
        mode: PlaybackMode.manual,
      ),
    );

    await tester.tap(find.text('Restaurar padrões'));
    await tester.pumpAndSettle();

    expect(controller.settings, const AppSettings());
    expect(repository.stored, const AppSettings());
    expect(find.text('Configurações restauradas'), findsOneWidget);
  });

  group('sem voz', () {
    Future<void> openUnavailable(WidgetTester tester) async {
      await open(tester);
      speaker.failOnSpeak = true;
      await tester.runAsync(() async {
        await speaker.speak('falha');
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pumpAndSettle();
    }

    testWidgets('mostra o aviso e desliga as opções de voz', (tester) async {
      await openUnavailable(tester);

      expect(find.textContaining('Voz indisponível'), findsOneWidget);
      expect(find.text('Tentar de novo'), findsOneWidget);
      final sample = tester.widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text('Ouvir amostra'),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      expect(sample.onPressed, isNull);
      expect(
        find.text('A reprodução automática precisa da voz.'),
        findsOneWidget,
      );
    });

    testWidgets('tocar numa voz não faz nada', (tester) async {
      await openUnavailable(tester);
      final before = repository.saves;

      await tester.tap(find.text('Português (Portugal) · Voz 1'));
      await tester.pumpAndSettle();

      expect(repository.saves, before);
    });

    testWidgets('"Tentar de novo" não derruba a tela', (tester) async {
      await openUnavailable(tester);

      await tester.tap(find.text('Tentar de novo'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('o último botão não fica atrás da barra de navegação', (
    tester,
  ) async {
    await open(tester);
    // Tela baixa, para o conteúdo precisar rolar, e barra de navegação de 120 px.
    tester.view.physicalSize = const Size(400, 700);
    tester.view.padding = const FakeViewPadding(bottom: 120);
    tester.view.viewPadding = const FakeViewPadding(bottom: 120);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Restaurar padrões'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();

    final bottom = tester.getBottomLeft(find.text('Restaurar padrões')).dy;
    expect(bottom, lessThanOrEqualTo(700 - 120));
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
  });

  testWidgets('funciona em tela pequena e com fonte grande', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester);
    tester.view.physicalSize = const Size(320, 568);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Configurações'), findsOneWidget);
  });
}
