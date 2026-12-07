import 'package:terco_virtual/domain/settings/playback_mode.dart';
import 'package:terco_virtual/domain/settings/voice_choice.dart';
import 'package:terco_virtual/domain/speech/speech_rate.dart';

/// Preferências do usuário. Imutável; [sanitized] garante valores seguros.
class AppSettings {
  const AppSettings({
    this.voiceChoice = const AutomaticVoice(),
    this.rate = SpeechRate.normal,
    this.mode = PlaybackMode.automatic,
    this.pauseBetweenPrayers = defaultPause,
  });

  /// Faixa de velocidade oferecida ao usuário (o plugin aceita de 0,0 a 1,0,
  /// mas abaixo de 0,25 a fala fica lenta demais para ser útil).
  static const double minRate = 0.25;
  static const double maxRate = 0.85;

  static const Duration defaultPause = Duration(milliseconds: 1200);
  static const Duration minPause = Duration.zero;
  static const Duration maxPause = Duration(seconds: 3);

  final VoiceChoice voiceChoice;
  final double rate;
  final PlaybackMode mode;

  /// Espera entre o fim de uma fala e o início da próxima, no modo automático.
  final Duration pauseBetweenPrayers;

  bool get isAutomatic => mode == PlaybackMode.automatic;

  /// Cópia com valores dentro das faixas válidas (NaN vira o padrão).
  AppSettings sanitized() {
    final safeRate = rate.isNaN
        ? SpeechRate.normal
        : rate.clamp(minRate, maxRate).toDouble();
    final pause = pauseBetweenPrayers < minPause
        ? minPause
        : (pauseBetweenPrayers > maxPause ? maxPause : pauseBetweenPrayers);
    return AppSettings(
      voiceChoice: voiceChoice,
      rate: safeRate,
      mode: mode,
      pauseBetweenPrayers: pause,
    );
  }

  AppSettings copyWith({
    VoiceChoice? voiceChoice,
    double? rate,
    PlaybackMode? mode,
    Duration? pauseBetweenPrayers,
  }) {
    return AppSettings(
      voiceChoice: voiceChoice ?? this.voiceChoice,
      rate: rate ?? this.rate,
      mode: mode ?? this.mode,
      pauseBetweenPrayers: pauseBetweenPrayers ?? this.pauseBetweenPrayers,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.voiceChoice == voiceChoice &&
      other.rate == rate &&
      other.mode == mode &&
      other.pauseBetweenPrayers == pauseBetweenPrayers;

  @override
  int get hashCode => Object.hash(voiceChoice, rate, mode, pauseBetweenPrayers);

  @override
  String toString() =>
      'AppSettings($voiceChoice, rate: $rate, $mode, pausa: $pauseBetweenPrayers)';
}
