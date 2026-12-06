import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/application/rosary_controller.dart';
import 'package:terco_virtual/domain/rosary/mystery_set.dart';
import 'package:terco_virtual/domain/rosary/rosary_step.dart';
import 'package:terco_virtual/domain/speech/pronunciation.dart';
import 'package:terco_virtual/domain/speech/speaker_state.dart';
import 'package:terco_virtual/domain/speech/speech_range.dart';

import '../support/fake_speaker.dart';
import '../support/rosary_test_app.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 5));

void main() {
  late FakeSpeaker speaker;

  setUp(() => speaker = FakeSpeaker());

  group('abertura', () {
    test('começa no primeiro passo, em silêncio, com o mistério do dia', () {
      final controller = buildController(speaker);
      addTearDown(controller.dispose);

      expect(controller.mysterySet, MysterySet.gozosos);
      expect(controller.suggestedMysterySet, MysterySet.gozosos);
      expect(controller.progress.index, 0);
      expect(controller.current.kind, StepKind.sinalDaCruz);
      expect(controller.isReading, isFalse);
      expect(speaker.spoken, isEmpty);
    });

    test('o mistério sugerido segue o dia da semana', () {
      final friday = DateTime(2026, 12, 11);
      final controller = buildController(speaker, now: friday);
      addTearDown(controller.dispose);

      expect(controller.mysterySet, MysterySet.dolorosos);
    });

    test('start com motor indisponível liga o modo só texto', () async {
      speaker.failOnSpeak = true;
      final controller = buildController(speaker);
      addTearDown(controller.dispose);
      await controller.start();

      controller.toggleReading();
      await settle();

      expect(controller.voiceUnavailable, isTrue);
      expect(controller.isSpeaking, isFalse);
    });
  });

  group('navegação', () {
    test('avançar e voltar mudam o passo e notificam', () {
      final controller = buildController(speaker);
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.next();
      expect(controller.progress.index, 1);
      controller.previous();
      expect(controller.progress.index, 0);

      expect(notifications, 2);
    });

    test('nas pontas, avançar e voltar não fazem nada', () {
      final controller = buildController(speaker);
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.previous();
      expect(controller.canGoBack, isFalse);
      for (var i = 0; i < controller.progress.steps.length + 5; i++) {
        controller.next();
      }

      expect(controller.canGoNext, isFalse);
      expect(controller.progress.isLast, isTrue);
      expect(notifications, controller.progress.steps.length - 1);
    });

    test('restart volta ao início, em silêncio', () async {
      final controller = buildController(speaker);
      addTearDown(controller.dispose);
      controller.toggleReading();
      controller.next();
      await settle();

      controller.restart();
      await settle();

      expect(controller.progress.index, 0);
      expect(controller.isReading, isFalse);
      expect(speaker.stopCount, greaterThan(0));
      expect(speaker.current, isNull);
    });

    test('currentBead acompanha o passo (cruz sem conta)', () {
      final controller = buildController(speaker);
      addTearDown(controller.dispose);

      expect(controller.currentBead, isNull);
      controller.next();
      controller.next();
      expect(controller.currentBead, 0);
    });
  });

  group('leitura em voz alta', () {
    test('avançar com a leitura desligada não fala', () async {
      final controller = buildController(speaker);
      addTearDown(controller.dispose);

      controller.next();
      await settle();

      expect(speaker.spoken, isEmpty);
    });

    test('ligar a leitura fala o passo atual', () async {
      final controller = buildController(speaker);
      addTearDown(controller.dispose);

      controller.toggleReading();
      await settle();

      expect(controller.isReading, isTrue);
      expect(speaker.spoken, [
        Pronunciation.forSpeech(controller.current.text),
      ]);
    });

    test('com a leitura ligada, avançar e voltar falam o novo passo', () async {
      final controller = buildController(speaker);
      addTearDown(controller.dispose);
      controller.toggleReading();

      controller.next();
      await settle();
      final second = Pronunciation.forSpeech(controller.current.text);
      controller.next();
      await settle();
      controller.previous();
      await settle();

      expect(speaker.spoken.last, second);
      expect(speaker.spoken, hasLength(4));
    });

    test('cada fala interrompe a anterior (sem fila)', () async {
      final controller = buildController(speaker);
      addTearDown(controller.dispose);
      controller.toggleReading();

      controller.next();
      controller.next();
      await settle();

      expect(speaker.current, Pronunciation.forSpeech(controller.current.text));
    });

    test('pausar para a fala; retomar fala o passo atual de novo', () async {
      final controller = buildController(speaker);
      addTearDown(controller.dispose);
      controller.toggleReading();
      controller.next();
      await settle();

      controller.toggleReading();
      await settle();
      expect(controller.isReading, isFalse);
      expect(speaker.current, isNull);

      controller.toggleReading();
      await settle();
      expect(speaker.current, Pronunciation.forSpeech(controller.current.text));
    });
  });

  group('indicador de falando', () {
    test('acende ao falar e apaga depois do atraso', () async {
      final controller = buildController(
        speaker,
        speakingDebounce: const Duration(milliseconds: 40),
      );
      addTearDown(controller.dispose);
      await controller.start();

      controller.toggleReading();
      await settle();
      expect(controller.isSpeaking, isTrue);

      speaker.finishSpeaking();
      await settle();
      expect(controller.isSpeaking, isTrue, reason: 'ainda dentro do atraso');

      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(controller.isSpeaking, isFalse);
    });

    test('não pisca quando uma fala interrompe a outra', () async {
      final controller = buildController(
        speaker,
        speakingDebounce: const Duration(milliseconds: 60),
      );
      addTearDown(controller.dispose);
      await controller.start();
      controller.toggleReading();
      await settle();

      final seen = <bool>[];
      controller.addListener(() => seen.add(controller.isSpeaking));

      // O motor emite idle e logo depois speaking ao trocar de fala.
      await speaker.stop();
      await speaker.speak('nova fala');
      await Future<void>.delayed(const Duration(milliseconds: 120));

      expect(seen, isNot(contains(false)));
      expect(controller.isSpeaking, isTrue);
    });
  });

  group('trecho lido (destaque)', () {
    Future<RosaryController> reading() async {
      final controller = buildController(speaker);
      addTearDown(controller.dispose);
      await controller.start();
      controller.toggleReading();
      await settle();
      return controller;
    }

    test('acompanha o progresso informado pela voz', () async {
      final controller = await reading();

      speaker.reportProgress(0, 2);
      await settle();
      expect(controller.spokenRange, const SpeechRange(0, 2));

      speaker.reportProgress(3, 7);
      await settle();
      expect(controller.spokenRange, const SpeechRange(3, 7));
    });

    test(
      'começa sem destaque e sem a leitura ligada ignora o progresso',
      () async {
        final controller = buildController(speaker);
        addTearDown(controller.dispose);
        await controller.start();

        speaker.reportProgress(0, 2);
        await settle();

        expect(controller.spokenRange, isNull);
      },
    );

    test(
      'ajusta o trecho ao tamanho do texto e ignora o que sobra fora',
      () async {
        final controller = await reading();
        final length = controller.current.text.length;

        speaker.reportProgress(length - 2, length + 50);
        await settle();
        expect(controller.spokenRange, SpeechRange(length - 2, length));

        speaker.reportProgress(length + 5, length + 9);
        await settle();
        expect(controller.spokenRange, SpeechRange(length - 2, length));
      },
    );

    test('avançar, voltar e pausar apagam o destaque', () async {
      final controller = await reading();

      speaker.reportProgress(0, 2);
      await settle();
      controller.next();
      expect(controller.spokenRange, isNull);

      speaker.finishSpeaking();
      speaker.reportProgress(0, 2);
      await settle();
      controller.previous();
      expect(controller.spokenRange, isNull);

      speaker.reportProgress(0, 2);
      await settle();
      controller.toggleReading();
      expect(controller.spokenRange, isNull);
    });

    test('o destaque some depois que a fala termina', () async {
      final controller = await reading();
      speaker.reportProgress(0, 2);
      await settle();

      speaker.finishSpeaking();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(controller.spokenRange, isNull);
    });
  });

  group('pronúncia', () {
    test(
      'a fala do Pai-Nosso usa "perdoâmos", mas a tela mantém "perdoamos"',
      () async {
        final controller = buildController(speaker);
        addTearDown(controller.dispose);
        controller.toggleReading();
        controller.next();
        controller.next();
        expect(controller.current.title, 'Pai-Nosso');
        await settle();

        expect(controller.current.text, contains('perdoamos'));
        expect(controller.current.text, isNot(contains('perdoâmos')));
        expect(speaker.current, contains('perdoâmos'));
        expect(speaker.current, isNot(contains('perdoamos')));
      },
    );
  });

  group('reprodução automática', () {
    late FakePreferences preferences;

    setUp(() {
      preferences = FakePreferences()
        ..autoAdvance = true
        ..pauseBetweenPrayers = const Duration(milliseconds: 30);
    });

    RosaryController build() {
      final controller = buildController(speaker, preferences: preferences);
      addTearDown(controller.dispose);
      return controller;
    }

    Future<void> pause([int ms = 80]) =>
        Future<void>.delayed(Duration(milliseconds: ms));

    test(
      'ao terminar a fala, espera a pausa e avança falando o próximo',
      () async {
        final controller = build();
        await controller.start();
        controller.toggleReading();
        await settle();
        expect(controller.progress.index, 0);

        speaker.finishSpeaking();
        expect(controller.progress.index, 0, reason: 'ainda na pausa');
        await pause();

        expect(controller.progress.index, 1);
        expect(
          speaker.current,
          Pronunciation.forSpeech(controller.current.text),
        );
      },
    );

    test('percorre vários passos sozinho', () async {
      final controller = build();
      await controller.start();
      controller.toggleReading();
      await settle();

      for (var i = 0; i < 3; i++) {
        speaker.finishSpeaking();
        await pause();
      }

      expect(controller.progress.index, 3);
    });

    test('no modo manual não avança sozinho', () async {
      preferences.autoAdvance = false;
      final controller = build();
      await controller.start();
      controller.toggleReading();
      await settle();

      speaker.finishSpeaking();
      await pause();

      expect(controller.progress.index, 0);
    });

    test('a leitura desligada nunca avança', () async {
      final controller = build();
      await controller.start();

      speaker.finishSpeaking();
      await pause();

      expect(controller.progress.index, 0);
    });

    test('cancelar a fala (stop) não avança', () async {
      final controller = build();
      await controller.start();
      controller.toggleReading();
      await settle();

      await speaker.stop();
      await pause();

      expect(controller.progress.index, 0);
    });

    test('interromper por uma nova fala não avança', () async {
      final controller = build();
      await controller.start();
      controller.toggleReading();
      await settle();

      // O usuário avança no meio da fala: a anterior é cancelada, sem completar.
      controller.next();
      await pause();

      expect(controller.progress.index, 1);
    });

    test('pausar durante a espera cancela o avanço', () async {
      final controller = build();
      await controller.start();
      controller.toggleReading();
      await settle();
      speaker.finishSpeaking();

      controller.toggleReading();
      await pause();

      expect(controller.progress.index, 0);
      expect(controller.isReading, isFalse);
    });

    test('avançar à mão durante a espera não pula um passo', () async {
      final controller = build();
      await controller.start();
      controller.toggleReading();
      await settle();
      speaker.finishSpeaking();

      controller.next();
      await pause();

      expect(controller.progress.index, 1);
    });

    test(
      'voltar durante a espera continua no automático a partir do novo passo',
      () async {
        final controller = build();
        await controller.start();
        controller.toggleReading();
        controller.next();
        controller.next();
        await settle();
        speaker.finishSpeaking();

        controller.previous();
        await settle();
        expect(controller.progress.index, 1);
        speaker.finishSpeaking();
        await pause();

        expect(controller.progress.index, 2);
      },
    );

    test('desligar o automático durante a espera cancela o avanço', () async {
      final controller = build();
      await controller.start();
      controller.toggleReading();
      await settle();
      speaker.finishSpeaking();

      preferences.autoAdvance = false;
      await pause();

      expect(controller.progress.index, 0);
    });

    test('trocar de mistério ou reiniciar cancela o avanço pendente', () async {
      final controller = build();
      await controller.start();
      controller.toggleReading();
      await settle();
      speaker.finishSpeaking();

      controller.selectMystery(MysterySet.gloriosos);
      await pause();

      expect(controller.progress.index, 0);
    });

    test('no último passo, ao terminar a fala, a leitura para', () async {
      final controller = build();
      await controller.start();
      while (controller.canGoNext) {
        controller.next();
      }
      controller.toggleReading();
      await settle();
      expect(controller.isReading, isTrue);

      speaker.finishSpeaking();
      await pause();

      expect(controller.isReading, isFalse);
      expect(controller.progress.isLast, isTrue);
    });

    test('o término da fala anterior, que chega depois de avançar, é ignorado', () async {
      final controller = build();
      await controller.start();
      controller.toggleReading();
      await settle();

      // A fala do passo 0 termina e, antes de o evento ser entregue, o usuário
      // já foi para o 1 e o 2: aquele término não pode valer para o passo 2.
      speaker.finishSpeaking();
      controller.next();
      controller.next();
      await pause();

      expect(controller.progress.index, 2);
    });

    test(
      'avançar rápido e deixar a fala terminar continua no automático',
      () async {
        final controller = build();
        await controller.start();
        controller.toggleReading();
        await settle();

        controller.next();
        controller.next();
        speaker.finishSpeaking();
        await pause();

        expect(controller.progress.index, 3);
      },
    );
  });

  group('trocar mistério', () {
    test('reinicia o terço em silêncio com os mistérios escolhidos', () async {
      final controller = buildController(speaker);
      addTearDown(controller.dispose);
      controller.toggleReading();
      controller.next();
      await settle();

      controller.selectMystery(MysterySet.gloriosos);
      await settle();

      expect(controller.mysterySet, MysterySet.gloriosos);
      expect(controller.progress.index, 0);
      expect(controller.isReading, isFalse);
      expect(speaker.current, isNull);
      expect(
        controller.progress.steps.any(
          (s) => s.text.contains('A Ressurreição de Jesus'),
        ),
        isTrue,
      );
    });

    test('escolher o mesmo conjunto não faz nada', () {
      final controller = buildController(speaker);
      addTearDown(controller.dispose);
      controller.next();
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.selectMystery(MysterySet.gozosos);

      expect(notifications, 0);
      expect(controller.progress.index, 1);
    });
  });

  group('positionLabel', () {
    String labelAt(int index) {
      final controller = buildController(speaker);
      addTearDown(controller.dispose);
      for (var i = 0; i < index; i++) {
        controller.next();
      }
      return controller.positionLabel;
    }

    test('orações iniciais', () {
      expect(labelAt(0), 'Orações iniciais');
      expect(labelAt(2), 'Orações iniciais');
      expect(labelAt(4), 'Orações iniciais · 2/3');
    });

    test('dentro de uma dezena', () {
      expect(labelAt(8), '1ª dezena');
      expect(labelAt(9), '1ª dezena');
      expect(labelAt(12), '1ª dezena · 3/10');
      expect(labelAt(20), '1ª dezena');
      expect(labelAt(8 + 14), '2ª dezena');
    });

    test('orações finais', () {
      final controller = buildController(speaker);
      addTearDown(controller.dispose);
      while (controller.canGoNext) {
        controller.next();
      }

      expect(controller.positionLabel, 'Orações finais');
      controller.previous();
      expect(controller.positionLabel, 'Orações finais');
    });
  });

  test('dispose não notifica depois de descartado', () async {
    final controller = buildController(speaker);
    await controller.start();
    controller.dispose();

    // Eventos tardios do motor não devem lançar.
    await speaker.speak('tarde');
    await settle();

    expect(speaker.state, SpeakerState.speaking);
  });
}
