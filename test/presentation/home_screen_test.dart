import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/domain/rosary/mystery_set.dart';
import 'package:terco_virtual/domain/rosary/rosary_step.dart';
import 'package:terco_virtual/presentation/rosary/rosary_view.dart';

import '../support/fake_speaker.dart';
import '../support/rosary_test_app.dart';

void main() {
  late FakeSpeaker speaker;

  setUp(() => speaker = FakeSpeaker());

  Future<void> open(
    WidgetTester tester, {
    DateTime? now,
    Size size = const Size(400, 800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final controller = buildController(speaker, now: now);
    addTearDown(controller.dispose);
    await controller.start();
    await pumpApp(tester, controller);
  }

  testWidgets('mostra o primeiro passo e o mistério do dia', (tester) async {
    await open(tester);

    expect(find.text('Terço Virtual'), findsOneWidget);
    expect(find.text('Mistérios Gozosos'), findsOneWidget);
    expect(find.text('Orações iniciais'), findsOneWidget);
    expect(find.text('Sinal da Cruz'), findsOneWidget);
    expect(find.textContaining('Em nome do Pai'), findsOneWidget);
    expect(find.byType(RosaryView), findsOneWidget);
  });

  testWidgets('destaca o trecho que a voz está lendo', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Iniciar a leitura em voz alta'));
    await tester.pump(const Duration(milliseconds: 20));

    speaker.reportProgress(3, 7); // "nome" em "Em nome do Pai..."
    await tester.pump(const Duration(milliseconds: 20));

    final highlighted = <String>[];
    for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
      rich.text.visitChildren((span) {
        if (span is TextSpan && span.style?.backgroundColor != null) {
          highlighted.add(span.text!);
        }
        return true;
      });
    }
    expect(highlighted, ['nome']);
    // O texto continua inteiro, só com destaque.
    final plain = tester
        .widgetList<RichText>(find.byType(RichText))
        .map((r) => r.text.toPlainText(includePlaceholders: false));
    expect(plain, contains(startsWith('Em nome do Pai')));
  });

  testWidgets('avançar e voltar trocam o texto da oração', (tester) async {
    await open(tester);

    await tester.tap(find.byTooltip('Avançar'));
    await tester.pumpAndSettle();
    expect(find.text('Creio'), findsOneWidget);
    expect(find.textContaining('Creio em Deus Pai'), findsOneWidget);

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('Sinal da Cruz'), findsOneWidget);
  });

  testWidgets('voltar fica desabilitado no primeiro passo', (tester) async {
    await open(tester);

    final back = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.arrow_back_rounded),
    );

    expect(back.onPressed, isNull);
  });

  testWidgets('iniciar a leitura fala o passo e o botão vira pausar', (
    tester,
  ) async {
    await open(tester);

    await tester.tap(find.byTooltip('Iniciar a leitura em voz alta'));
    await tester.pumpAndSettle();

    expect(speaker.current, contains('Em nome do Pai'));
    expect(find.byTooltip('Pausar a leitura'), findsOneWidget);
    expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);

    await tester.tap(find.byTooltip('Avançar'));
    await tester.pumpAndSettle();
    expect(speaker.current, contains('Creio em Deus Pai'));

    await tester.tap(find.byTooltip('Pausar a leitura'));
    await tester.pumpAndSettle();
    expect(speaker.current, isNull);
    expect(find.byTooltip('Iniciar a leitura em voz alta'), findsOneWidget);
  });

  testWidgets('reiniciar volta ao primeiro passo', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Avançar'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Reiniciar o terço'));
    await tester.pumpAndSettle();

    expect(find.text('Sinal da Cruz'), findsOneWidget);
  });

  testWidgets('trocar o mistério no início não pede confirmação', (
    tester,
  ) async {
    await open(tester);

    await tester.tap(find.text('Mistérios Gozosos'));
    await tester.pumpAndSettle();
    expect(find.text('Mistério do dia'), findsOneWidget);

    await tester.tap(find.text('Mistérios Gloriosos'));
    await tester.pumpAndSettle();

    expect(find.text('Mistérios Gloriosos'), findsOneWidget);
    expect(find.text('Trocar os mistérios?'), findsNothing);
  });

  testWidgets('trocar o mistério no meio pede confirmação', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Avançar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mistérios Gozosos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mistérios Dolorosos'));
    await tester.pumpAndSettle();
    expect(find.text('Trocar os mistérios?'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Mistérios Gozosos'), findsOneWidget);
    expect(find.text('Creio'), findsOneWidget);

    await tester.tap(find.text('Mistérios Gozosos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mistérios Dolorosos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trocar'));
    await tester.pumpAndSettle();

    expect(find.text('Mistérios Dolorosos'), findsOneWidget);
    expect(find.text('Sinal da Cruz'), findsOneWidget);
  });

  testWidgets('o mistério do dia muda com o dia da semana', (tester) async {
    await open(tester, now: DateTime(2026, 12, 10)); // quinta

    expect(
      find.text('Mistérios ${MysterySet.luminosos.label}'),
      findsOneWidget,
    );
  });

  testWidgets('sem voz, mostra o aviso de modo só texto', (tester) async {
    speaker.failOnSpeak = true;
    await open(tester);

    await tester.tap(find.byTooltip('Iniciar a leitura em voz alta'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Voz indisponível'), findsOneWidget);
    // O terço continua funcionando só com texto.
    await tester.tap(find.byTooltip('Avançar'));
    await tester.pumpAndSettle();
    expect(find.text('Creio'), findsOneWidget);
  });

  testWidgets('o terço tem descrição para leitor de tela', (tester) async {
    await open(tester);
    expect(find.bySemanticsLabel('Terço, na cruz'), findsOneWidget);

    await tester.tap(find.byTooltip('Avançar'));
    await tester.tap(find.byTooltip('Avançar'));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Terço, conta 1 de 59'), findsOneWidget);
  });

  testWidgets('funciona em paisagem sem estourar o layout', (tester) async {
    await open(tester, size: const Size(800, 400));

    expect(tester.takeException(), isNull);
    expect(find.byType(RosaryView), findsOneWidget);
    expect(find.byTooltip('Avançar'), findsOneWidget);
  });

  testWidgets('funciona em tela pequena e com fonte grande', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester, size: const Size(320, 568));

    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Avançar'), findsOneWidget);
  });

  testWidgets('o texto longo da oração rola', (tester) async {
    await open(tester, size: const Size(360, 640));
    for (var i = 0; i < 1; i++) {
      await tester.tap(find.byTooltip('Avançar'));
    }
    await tester.pumpAndSettle();

    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('layout com pouca altura e em tablet', () {
    /// Vai até a Salve Rainha, a oração mais longa depois do Creio.
    Future<void> openOnSalveRainha(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final controller = buildController(speaker);
      addTearDown(controller.dispose);
      await controller.start();
      while (controller.current.kind != StepKind.salveRainha) {
        controller.next();
      }
      expect(controller.current.kind, StepKind.salveRainha);
      await pumpApp(tester, controller);
    }

    for (final (name, size, scale) in [
      ('paisagem em celular', const Size(640, 360), 1.0),
      ('paisagem em celular pequeno, fonte 1,5x', const Size(568, 320), 1.5),
      ('retrato em celular pequeno, fonte 1,5x', const Size(320, 568), 1.5),
    ]) {
      testWidgets('oração longa nunca fica cortada: $name', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await openOnSalveRainha(tester, size);

        expect(tester.takeException(), isNull);
        // Não basta rolar: o cartão precisa mostrar uma parte útil da oração.
        final card = tester.getRect(find.byType(SingleChildScrollView));
        expect(card.height, greaterThanOrEqualTo(120));
        // O fim da oração é alcançável rolando o cartão.
        await tester.scrollUntilVisible(
          find.textContaining('promessas de Cristo'),
          80,
          scrollable: find.descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(Scrollable),
          ),
        );
        expect(tester.takeException(), isNull);
        // E os controles seguem visíveis na tela.
        final avancar = tester.getRect(find.byTooltip('Avançar'));
        expect(avancar.bottom, lessThanOrEqualTo(size.height));
      });
    }

    testWidgets('em paisagem o cabeçalho fica colado na barra, sem tapar o '
        'botão de configurações', (tester) async {
      await openOnSalveRainha(tester, const Size(640, 360));

      final chip = tester.getRect(find.byType(ActionChip));
      final settings = tester.getRect(find.byTooltip('Configurações'));
      // Barra de título (56) + respiro (4); antes eram mais 56 de padding.
      expect(chip.top, lessThanOrEqualTo(64));
      // O chip fica na coluna do terço (metade esquerda).
      expect(chip.right, lessThanOrEqualTo(640 / 2));
      expect(chip.overlaps(settings), isFalse);
    });

    testWidgets('em tablet em retrato, cartão e controles têm largura '
        'limitada', (tester) async {
      await openOnSalveRainha(tester, const Size(800, 1280));

      expect(tester.takeException(), isNull);
      final card = tester.getRect(find.byType(SingleChildScrollView));
      final controls = tester.getRect(find.byTooltip('Reiniciar o terço'));
      final next = tester.getRect(find.byTooltip('Avançar'));
      expect(card.width, lessThanOrEqualTo(560));
      expect(next.right - controls.left, lessThanOrEqualTo(560));
    });
  });
}
