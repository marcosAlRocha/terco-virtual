import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:terco_virtual/data/settings/shared_preferences_settings_repository.dart';
import 'package:terco_virtual/domain/logging/logger.dart';
import 'package:terco_virtual/domain/settings/app_settings.dart';
import 'package:terco_virtual/domain/settings/playback_mode.dart';
import 'package:terco_virtual/domain/settings/voice_choice.dart';
import 'package:terco_virtual/domain/speech/voice.dart';

class _RecordingLogger implements Logger {
  final warns = <String>[];
  final errors = <String>[];

  @override
  void info(String message) {}

  @override
  void warn(String message, {Object? error, StackTrace? stackTrace}) =>
      warns.add(message);

  @override
  void error(String message, {Object? error, StackTrace? stackTrace}) =>
      errors.add(message);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _RecordingLogger logger;
  late SharedPreferencesSettingsRepository repository;

  Future<void> seed(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
  }

  setUp(() {
    logger = _RecordingLogger();
    repository = SharedPreferencesSettingsRepository(logger: logger);
  });

  test('sem nada salvo, devolve os padrões sem registrar nada', () async {
    await seed({});

    final settings = await repository.load();

    expect(settings, const AppSettings());
    expect(logger.warns, isEmpty);
  });

  test('salvar e ler devolve as mesmas configurações', () async {
    await seed({});
    const saved = AppSettings(
      voiceChoice: SpecificVoice(
        Voice(name: 'pt-br-x-pte-local', locale: 'pt-BR'),
      ),
      rate: 0.7,
      mode: PlaybackMode.automatic,
      pauseBetweenPrayers: Duration(milliseconds: 2000),
    );

    await repository.save(saved);
    final loaded = await repository.load();

    expect(loaded, saved);
  });

  test('guarda cada tipo de escolha de voz', () async {
    await seed({});

    await repository.save(const AppSettings(voiceChoice: DeviceDefaultVoice()));
    expect((await repository.load()).voiceChoice, const DeviceDefaultVoice());

    await repository.save(const AppSettings(voiceChoice: AutomaticVoice()));
    expect((await repository.load()).voiceChoice, const AutomaticVoice());
  });

  test('voltar de voz específica para automática apaga o nome salvo', () async {
    await seed({});
    await repository.save(
      const AppSettings(
        voiceChoice: SpecificVoice(Voice(name: 'x', locale: 'pt-BR')),
      ),
    );

    await repository.save(const AppSettings());

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('voice_name'), isFalse);
    expect(prefs.containsKey('voice_locale'), isFalse);
  });

  group('valores inválidos caem em padrões seguros e são registrados', () {
    test('velocidade fora da faixa é ajustada', () async {
      await seed({'rate': 9.0});

      final settings = await repository.load();

      expect(settings.rate, AppSettings.maxRate);
      expect(logger.warns.single, contains('Velocidade'));
    });

    test('velocidade com tipo errado usa o padrão', () async {
      await seed({'rate': 'rápida'});

      final settings = await repository.load();

      expect(settings.rate, const AppSettings().rate);
      expect(logger.warns.single, contains('tipo inesperado'));
    });

    test('modo desconhecido volta para o padrão (automático)', () async {
      await seed({'playback_mode': 'turbo'});

      final settings = await repository.load();

      expect(settings.mode, PlaybackMode.automatic);
      expect(logger.warns.single, contains('Modo'));
    });

    test('pausa fora da faixa é ajustada', () async {
      await seed({'pause_ms': 999999});

      final settings = await repository.load();

      expect(settings.pauseBetweenPrayers, AppSettings.maxPause);
      expect(logger.warns.single, contains('Pausa'));
    });

    test('pausa negativa vira zero', () async {
      await seed({'pause_ms': -50});

      final settings = await repository.load();

      expect(settings.pauseBetweenPrayers, Duration.zero);
    });

    test('voz específica incompleta vira automática', () async {
      await seed({'voice_kind': 'specific', 'voice_name': 'so-nome'});

      final settings = await repository.load();

      expect(settings.voiceChoice, const AutomaticVoice());
      expect(logger.warns.single, contains('incompleta'));
    });

    test('tipo de voz desconhecido vira automática', () async {
      await seed({'voice_kind': 'xyz'});

      final settings = await repository.load();

      expect(settings.voiceChoice, const AutomaticVoice());
      expect(logger.warns.single, contains('inválido'));
    });
  });

  test('falha ao ler não derruba: devolve os padrões e registra', () async {
    // Sem inicializar o mock, o plugin não responde.
    SharedPreferences.resetStatic();

    final settings = await repository.load();

    expect(settings, const AppSettings());
  });
}
