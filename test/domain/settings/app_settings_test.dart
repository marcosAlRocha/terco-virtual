import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/domain/settings/app_settings.dart';
import 'package:terco_virtual/domain/settings/playback_mode.dart';
import 'package:terco_virtual/domain/settings/voice_choice.dart';
import 'package:terco_virtual/domain/speech/speech_rate.dart';
import 'package:terco_virtual/domain/speech/voice.dart';

void main() {
  group('AppSettings', () {
    test(
      'os padrões são voz automática, velocidade normal, automático e 1,2 s',
      () {
        const settings = AppSettings();

        expect(settings.voiceChoice, const AutomaticVoice());
        expect(settings.rate, SpeechRate.normal);
        expect(settings.mode, PlaybackMode.automatic);
        expect(
          settings.pauseBetweenPrayers,
          const Duration(milliseconds: 1200),
        );
        expect(settings.isAutomatic, isTrue);
      },
    );

    test('sanitized limita a velocidade à faixa oferecida', () {
      expect(
        const AppSettings(rate: 0.0).sanitized().rate,
        AppSettings.minRate,
      );
      expect(const AppSettings(rate: 5).sanitized().rate, AppSettings.maxRate);
      expect(const AppSettings(rate: 0.5).sanitized().rate, 0.5);
    });

    test('sanitized troca NaN pela velocidade normal', () {
      expect(AppSettings(rate: double.nan).sanitized().rate, SpeechRate.normal);
    });

    test('sanitized limita a pausa entre 0 e 3 segundos', () {
      expect(
        const AppSettings(pauseBetweenPrayers: Duration(seconds: -2))
            .sanitized()
            .pauseBetweenPrayers,
        Duration.zero,
      );
      expect(
        const AppSettings(pauseBetweenPrayers: Duration(seconds: 30))
            .sanitized()
            .pauseBetweenPrayers,
        AppSettings.maxPause,
      );
    });

    test('copyWith troca só o que foi pedido', () {
      const original = AppSettings();

      final changed = original.copyWith(
        mode: PlaybackMode.automatic,
        rate: 0.7,
      );

      expect(changed.mode, PlaybackMode.automatic);
      expect(changed.rate, 0.7);
      expect(changed.voiceChoice, original.voiceChoice);
      expect(changed.pauseBetweenPrayers, original.pauseBetweenPrayers);
      expect(changed.isAutomatic, isTrue);
    });

    test('igualdade e hashCode por valor', () {
      const a = AppSettings(rate: 0.6);
      const b = AppSettings(rate: 0.6);

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a == const AppSettings(rate: 0.7), isFalse);
      expect(a.toString(), contains('0.6'));
    });
  });

  group('VoiceChoice', () {
    const voice = Voice(name: 'pt-br-x', locale: 'pt-BR');

    test('igualdade por tipo e, na específica, pela voz', () {
      expect(const AutomaticVoice(), const AutomaticVoice());
      expect(const DeviceDefaultVoice(), const DeviceDefaultVoice());
      expect(const SpecificVoice(voice), const SpecificVoice(voice));
      expect(const AutomaticVoice() == const DeviceDefaultVoice(), isFalse);
      expect(
        const SpecificVoice(voice) ==
            const SpecificVoice(Voice(name: 'outra', locale: 'pt-BR')),
        isFalse,
      );
    });

    test('hashCode e toString são consistentes', () {
      expect(const AutomaticVoice().hashCode, const AutomaticVoice().hashCode);
      expect(
        const DeviceDefaultVoice().hashCode,
        const DeviceDefaultVoice().hashCode,
      );
      expect(
        const SpecificVoice(voice).hashCode,
        const SpecificVoice(voice).hashCode,
      );
      expect(const AutomaticVoice().toString(), contains('Automatic'));
      expect(const DeviceDefaultVoice().toString(), contains('Device'));
      expect(const SpecificVoice(voice).toString(), contains('pt-br-x'));
    });
  });
}
