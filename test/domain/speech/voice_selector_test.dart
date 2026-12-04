import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/domain/logging/logger.dart';
import 'package:terco_virtual/domain/speech/speech_rate.dart';
import 'package:terco_virtual/domain/speech/voice.dart';
import 'package:terco_virtual/domain/speech/voice_selector.dart';

import '../../support/fake_speaker.dart';

class _RecordingLogger implements Logger {
  final infos = <String>[];
  final warns = <String>[];

  @override
  void info(String message) => infos.add(message);

  @override
  void warn(String message, {Object? error, StackTrace? stackTrace}) =>
      warns.add(message);

  @override
  void error(String message, {Object? error, StackTrace? stackTrace}) {}
}

void main() {
  const ptBr = Voice(name: 'pt-br-x-abc', locale: 'pt-BR');
  const ptBrUnderscore = Voice(name: 'pt-br-y', locale: 'pt_BR');
  const ptPt = Voice(name: 'pt-pt-x', locale: 'pt-PT');
  const english = Voice(name: 'en-us-x', locale: 'en-US');
  const spanish = Voice(name: 'es-x', locale: 'es-ES');

  late _RecordingLogger logger;
  late VoiceSelector selector;

  setUp(() {
    logger = _RecordingLogger();
    selector = VoiceSelector(logger);
  });

  group('Voice', () {
    test('reconhece pt-BR com hífen ou sublinhado, sem diferenciar caixa', () {
      expect(ptBr.isBrazilianPortuguese, isTrue);
      expect(ptBrUnderscore.isBrazilianPortuguese, isTrue);
      expect(
        const Voice(name: 'a', locale: 'PT-br').isBrazilianPortuguese,
        isTrue,
      );
      expect(ptPt.isBrazilianPortuguese, isFalse);
    });

    test('reconhece qualquer português', () {
      expect(ptPt.isPortuguese, isTrue);
      expect(const Voice(name: 'a', locale: 'pt').isPortuguese, isTrue);
      expect(english.isPortuguese, isFalse);
      expect(const Voice(name: 'a', locale: 'ptx').isPortuguese, isFalse);
    });

    test('isUsableOffline exige voz instalada e sem internet', () {
      expect(ptBr.isUsableOffline, isTrue);
      expect(
        const Voice(
          name: 'a',
          locale: 'pt-BR',
          requiresNetwork: true,
        ).isUsableOffline,
        isFalse,
      );
      expect(
        const Voice(
          name: 'a',
          locale: 'pt-BR',
          isInstalled: false,
        ).isUsableOffline,
        isFalse,
      );
    });

    test('igualdade e hashCode por nome e idioma', () {
      expect(
        const Voice(name: 'a', locale: 'pt-BR'),
        const Voice(name: 'a', locale: 'pt-BR'),
      );
      expect(
        const Voice(name: 'a', locale: 'pt-BR').hashCode,
        const Voice(name: 'a', locale: 'pt-BR').hashCode,
      );
      expect(const Voice(name: 'a', locale: 'pt-BR') == ptBr, isFalse);
      expect(ptBr.toString(), contains('pt-BR'));
    });
  });

  group('VoiceSelector.select', () {
    test('prefere pt-BR mesmo havendo outras vozes antes na lista', () {
      final chosen = selector.select([english, ptPt, ptBr, spanish]);

      expect(chosen, ptBr);
      expect(logger.warns, isEmpty);
      expect(logger.infos, hasLength(1));
    });

    test('sem pt-BR, usa qualquer português e registra o fallback', () {
      final chosen = selector.select([english, ptPt]);

      expect(chosen, ptPt);
      expect(logger.warns.single, contains('Sem voz pt-BR'));
    });

    test('sem português, devolve null (voz padrão) e registra', () {
      final chosen = selector.select([english, spanish]);

      expect(chosen, isNull);
      expect(logger.warns.single, contains('padrão do aparelho'));
    });

    test('lista vazia devolve null', () {
      expect(selector.select(const []), isNull);
    });

    const localPtBr = Voice(name: 'pt-br-local', locale: 'pt-BR');
    const networkPtBr = Voice(
      name: 'pt-br-network',
      locale: 'pt-BR',
      requiresNetwork: true,
    );
    const networkPtPt = Voice(
      name: 'pt-pt-network',
      locale: 'pt-PT',
      requiresNetwork: true,
    );
    const notInstalledPtBr = Voice(
      name: 'pt-br-nao-instalada',
      locale: 'pt-BR',
      isInstalled: false,
    );

    test('prefere pt-BR local a pt-BR que exige internet', () {
      expect(selector.select([networkPtBr, localPtBr]), localPtBr);
    });

    test('prefere português local a pt-BR que exige internet (offline)', () {
      final chosen = selector.select([networkPtBr, ptPt]);

      expect(chosen, ptPt);
      expect(logger.warns.single, contains('local em português'));
    });

    test('sem voz local, usa pt-BR que exige internet e registra', () {
      final chosen = selector.select([english, networkPtPt, networkPtBr]);

      expect(chosen, networkPtBr);
      expect(logger.warns.single, contains('exige internet'));
    });

    test('sem pt-BR, usa português que exige internet', () {
      expect(selector.select([english, networkPtPt]), networkPtPt);
    });

    test('nunca escolhe voz não instalada', () {
      expect(selector.select([notInstalledPtBr, english]), isNull);
      expect(selector.select([notInstalledPtBr, ptPt]), ptPt);
    });
  });

  group('VoiceSelector.applyBest', () {
    test('aplica a melhor voz no Speaker', () async {
      final speaker = FakeSpeaker(voices: [english, ptBr]);

      final applied = await selector.applyBest(speaker);

      expect(applied, ptBr);
      expect(speaker.voice, ptBr);
    });

    test('sem português, volta para a voz padrão (null)', () async {
      final speaker = FakeSpeaker(voices: [english])..voice = ptBr;

      final applied = await selector.applyBest(speaker);

      expect(applied, isNull);
      expect(speaker.voice, isNull);
    });
  });

  group('SpeechRate', () {
    test('mantém valores dentro da faixa', () {
      expect(SpeechRate.sanitize(0.3), 0.3);
      expect(SpeechRate.sanitize(0), 0);
      expect(SpeechRate.sanitize(1), 1);
    });

    test('limita valores fora da faixa e troca NaN pelo normal', () {
      expect(SpeechRate.sanitize(-1), SpeechRate.min);
      expect(SpeechRate.sanitize(5), SpeechRate.max);
      expect(SpeechRate.sanitize(double.nan), SpeechRate.normal);
    });
  });
}
