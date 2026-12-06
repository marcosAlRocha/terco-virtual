import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/application/settings_controller.dart';
import 'package:terco_virtual/domain/logging/logger.dart';
import 'package:terco_virtual/domain/settings/app_settings.dart';
import 'package:terco_virtual/domain/settings/playback_mode.dart';
import 'package:terco_virtual/domain/settings/voice_choice.dart';
import 'package:terco_virtual/domain/speech/voice.dart';

import '../support/fake_speaker.dart';
import '../support/rosary_test_app.dart';

class _RecordingLogger implements Logger {
  final warns = <String>[];

  @override
  void info(String message) {}

  @override
  void warn(String message, {Object? error, StackTrace? stackTrace}) =>
      warns.add(message);

  @override
  void error(String message, {Object? error, StackTrace? stackTrace}) {}
}

void main() {
  const ptBrLocal = Voice(name: 'pt-br-local', locale: 'pt-BR');
  const ptBrNet = Voice(
    name: 'pt-br-net',
    locale: 'pt-BR',
    requiresNetwork: true,
  );
  const ptPt = Voice(name: 'pt-pt-local', locale: 'pt-PT');
  const english = Voice(name: 'en-local', locale: 'en-US');
  const notInstalled = Voice(
    name: 'pt-br-x',
    locale: 'pt-BR',
    isInstalled: false,
  );

  late FakeSpeaker speaker;
  late InMemorySettingsRepository repository;

  setUp(() {
    speaker = FakeSpeaker(
      voices: const [english, ptBrNet, ptPt, ptBrLocal, notInstalled],
    );
    repository = InMemorySettingsRepository();
  });

  SettingsController build({Logger? logger}) =>
      buildSettings(speaker, repository: repository, logger: logger);

  group('start', () {
    test('aplica os padrões: voz automática e velocidade normal', () async {
      final controller = build();
      addTearDown(controller.dispose);

      await controller.start();

      expect(controller.settings, const AppSettings());
      expect(speaker.voice, ptBrLocal);
      expect(controller.activeVoice, ptBrLocal);
      expect(controller.automaticVoice, ptBrLocal);
      expect(speaker.rate, 0.5);
      expect(controller.voiceUnavailable, isFalse);
    });

    test('só lista vozes locais instaladas (sem as de rede)', () async {
      final controller = build();
      addTearDown(controller.dispose);

      await controller.start();

      expect(controller.voices, isNot(contains(notInstalled)));
      expect(controller.voices, isNot(contains(ptBrNet)));
      expect(controller.voices, hasLength(3));
    });

    test('portugueseVoices põe pt-BR primeiro e omite as de rede', () async {
      final controller = build();
      addTearDown(controller.dispose);
      await controller.start();

      expect(controller.portugueseVoices, [ptBrLocal, ptPt]);
    });

    test('voz de rede salva cai na automática local', () async {
      repository.stored = const AppSettings(
        voiceChoice: SpecificVoice(ptBrNet),
      );
      final controller = build();
      addTearDown(controller.dispose);

      await controller.start();

      expect(speaker.voice, ptBrLocal);
      expect(controller.activeVoice, ptBrLocal);
    });

    test('orderedVoices põe o português antes dos outros idiomas', () async {
      final controller = build();
      addTearDown(controller.dispose);
      await controller.start();

      expect(controller.orderedVoices, [ptBrLocal, ptPt, english]);
    });

    test('usa a voz salva quando ela existe', () async {
      repository.stored = const AppSettings(
        voiceChoice: SpecificVoice(ptPt),
        rate: 0.7,
      );
      final controller = build();
      addTearDown(controller.dispose);

      await controller.start();

      expect(speaker.voice, ptPt);
      expect(speaker.rate, 0.7);
    });

    test(
      'voz salva que sumiu cai na automática, sem apagar a escolha',
      () async {
        final logger = _RecordingLogger();
        const gone = Voice(name: 'sumiu', locale: 'pt-BR');
        repository.stored = const AppSettings(voiceChoice: SpecificVoice(gone));
        final controller = build(logger: logger);
        addTearDown(controller.dispose);

        await controller.start();

        expect(speaker.voice, ptBrLocal);
        expect(controller.settings.voiceChoice, const SpecificVoice(gone));
        expect(
          logger.warns.any((m) => m.contains('não está mais disponível')),
          isTrue,
        );
      },
    );

    test('"padrão do aparelho" usa a voz padrão', () async {
      repository.stored = const AppSettings(voiceChoice: DeviceDefaultVoice());
      final controller = build();
      addTearDown(controller.dispose);

      await controller.start();

      expect(speaker.voice, isNull);
      expect(controller.activeVoice, isNull);
    });

    test(
      'sem nenhuma voz em português, a automática é a padrão do aparelho',
      () async {
        speaker.voices = const [english];
        final controller = build();
        addTearDown(controller.dispose);

        await controller.start();

        expect(controller.automaticVoice, isNull);
        expect(speaker.voice, isNull);
      },
    );

    test('motor indisponível: avisa e desliga o modo automático', () async {
      repository.stored = const AppSettings(mode: PlaybackMode.automatic);
      speaker.failOnSpeak = true;
      final controller = build();
      addTearDown(controller.dispose);
      await controller.start();
      expect(controller.autoAdvance, isTrue);

      await speaker.speak('falha');
      await Future<void>.delayed(Duration.zero);

      expect(controller.voiceUnavailable, isTrue);
      expect(controller.autoAdvance, isFalse);
      expect(controller.settings.mode, PlaybackMode.automatic);
    });
  });

  group('mudanças', () {
    late SettingsController controller;

    setUp(() async {
      controller = build();
      await controller.start();
    });

    tearDown(() => controller.dispose());

    test('escolher uma voz aplica, salva e fala a amostra', () async {
      await controller.selectVoice(const SpecificVoice(ptPt));

      expect(speaker.voice, ptPt);
      expect(controller.activeVoice, ptPt);
      expect(repository.stored.voiceChoice, const SpecificVoice(ptPt));
      expect(speaker.spoken, [SettingsController.sampleText]);
    });

    test('escolher sem amostra não fala', () async {
      await controller.selectVoice(const DeviceDefaultVoice(), sample: false);

      expect(speaker.voice, isNull);
      expect(speaker.spoken, isEmpty);
      expect(repository.stored.voiceChoice, const DeviceDefaultVoice());
    });

    test('voltar para a automática reaplica a melhor voz', () async {
      await controller.selectVoice(const SpecificVoice(ptPt), sample: false);

      await controller.selectVoice(const AutomaticVoice(), sample: false);

      expect(speaker.voice, ptBrLocal);
    });

    test('velocidade é aplicada na hora e salva só ao confirmar', () async {
      final saves = repository.saves;

      await controller.setRate(0.4, commit: false);
      expect(speaker.rate, 0.4);
      expect(repository.saves, saves);

      await controller.setRate(0.4);
      expect(repository.stored.rate, 0.4);
      expect(repository.saves, saves + 1);
    });

    test('velocidade fora da faixa é limitada', () async {
      await controller.setRate(3);
      expect(controller.settings.rate, AppSettings.maxRate);

      await controller.setRate(-1);
      expect(controller.settings.rate, AppSettings.minRate);

      await controller.setRate(double.nan);
      expect(controller.settings.rate, 0.5);
    });

    test('modo e pausa são salvos e expostos às preferências', () async {
      await controller.setMode(PlaybackMode.automatic);
      await controller.setPause(const Duration(milliseconds: 2400));

      expect(controller.autoAdvance, isTrue);
      expect(
        controller.pauseBetweenPrayers,
        const Duration(milliseconds: 2400),
      );
      expect(repository.stored.mode, PlaybackMode.automatic);
      expect(
        repository.stored.pauseBetweenPrayers,
        const Duration(milliseconds: 2400),
      );
    });

    test('a pausa é limitada a 3 segundos', () async {
      await controller.setPause(const Duration(seconds: 20));

      expect(controller.pauseBetweenPrayers, AppSettings.maxPause);
    });

    test('mudar a pausa sem confirmar não salva', () async {
      final saves = repository.saves;

      await controller.setPause(const Duration(seconds: 2), commit: false);

      expect(repository.saves, saves);
    });

    test('restaurar padrões volta tudo e salva', () async {
      await controller.selectVoice(const SpecificVoice(ptPt), sample: false);
      await controller.setRate(0.8);
      await controller.setMode(PlaybackMode.automatic);

      await controller.resetToDefaults();

      expect(controller.settings, const AppSettings());
      expect(repository.stored, const AppSettings());
      expect(speaker.voice, ptBrLocal);
      expect(speaker.rate, 0.5);
    });

    test('notifica a cada mudança', () async {
      var notifications = 0;
      controller.addListener(() => notifications++);

      await controller.setRate(0.6);
      await controller.setMode(PlaybackMode.automatic);

      expect(notifications, 2);
    });
  });

  group('amostra', () {
    test('com o motor indisponível não fala', () async {
      speaker.failOnSpeak = true;
      final controller = build();
      addTearDown(controller.dispose);
      await controller.start();
      await speaker.speak('falha');

      await controller.playSample();

      expect(speaker.spoken, isEmpty);
    });

    test('retryVoice prepara o motor de novo', () async {
      final controller = build();
      addTearDown(controller.dispose);

      await controller.retryVoice();

      expect(speaker.voice, ptBrLocal);
    });
  });

  test('dispose não notifica depois de descartado', () async {
    final controller = build();
    await controller.start();
    controller.dispose();

    await speaker.speak('tarde');
    await Future<void>.delayed(Duration.zero);
  });
}
