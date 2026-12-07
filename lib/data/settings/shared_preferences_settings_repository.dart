import 'package:shared_preferences/shared_preferences.dart';
import 'package:terco_virtual/domain/logging/logger.dart';
import 'package:terco_virtual/domain/settings/app_settings.dart';
import 'package:terco_virtual/domain/settings/playback_mode.dart';
import 'package:terco_virtual/domain/settings/settings_repository.dart';
import 'package:terco_virtual/domain/settings/voice_choice.dart';
import 'package:terco_virtual/domain/speech/voice.dart';

/// [SettingsRepository] com `shared_preferences`.
///
/// Valores ausentes ou inválidos caem no padrão e são registrados em log.
class SharedPreferencesSettingsRepository implements SettingsRepository {
  SharedPreferencesSettingsRepository({required this.logger});

  final Logger logger;

  static const _voiceKind = 'voice_kind';
  static const _voiceName = 'voice_name';
  static const _voiceLocale = 'voice_locale';
  static const _rate = 'rate';
  static const _mode = 'playback_mode';
  static const _pauseMs = 'pause_ms';

  static const _kindAutomatic = 'automatic';
  static const _kindDevice = 'device';
  static const _kindSpecific = 'specific';

  @override
  Future<AppSettings> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      const defaults = AppSettings();

      final settings = AppSettings(
        voiceChoice: _readVoice(prefs),
        rate: _readRate(prefs, defaults.rate),
        mode: _readMode(prefs, defaults.mode),
        pauseBetweenPrayers: _readPause(prefs, defaults.pauseBetweenPrayers),
      );
      return settings.sanitized();
    } catch (error, stack) {
      logger.error(
        'Não foi possível ler as configurações; usando os padrões',
        error: error,
        stackTrace: stack,
      );
      return const AppSettings();
    }
  }

  @override
  Future<void> save(AppSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final safe = settings.sanitized();

      switch (safe.voiceChoice) {
        case AutomaticVoice():
          await prefs.setString(_voiceKind, _kindAutomatic);
          await prefs.remove(_voiceName);
          await prefs.remove(_voiceLocale);
        case DeviceDefaultVoice():
          await prefs.setString(_voiceKind, _kindDevice);
          await prefs.remove(_voiceName);
          await prefs.remove(_voiceLocale);
        case SpecificVoice(:final voice):
          await prefs.setString(_voiceKind, _kindSpecific);
          await prefs.setString(_voiceName, voice.name);
          await prefs.setString(_voiceLocale, voice.locale);
      }
      await prefs.setDouble(_rate, safe.rate);
      await prefs.setString(_mode, safe.mode.name);
      await prefs.setInt(_pauseMs, safe.pauseBetweenPrayers.inMilliseconds);
    } catch (error, stack) {
      logger.error(
        'Não foi possível salvar as configurações',
        error: error,
        stackTrace: stack,
      );
    }
  }

  VoiceChoice _readVoice(SharedPreferences prefs) {
    final kind = _read<String>(prefs, _voiceKind);
    switch (kind) {
      case null:
      case _kindAutomatic:
        return const AutomaticVoice();
      case _kindDevice:
        return const DeviceDefaultVoice();
      case _kindSpecific:
        final name = _read<String>(prefs, _voiceName);
        final locale = _read<String>(prefs, _voiceLocale);
        if (name == null || name.isEmpty || locale == null || locale.isEmpty) {
          logger.warn('Voz salva incompleta; usando a voz automática');
          return const AutomaticVoice();
        }
        return SpecificVoice(Voice(name: name, locale: locale));
      default:
        logger.warn(
          'Tipo de voz salvo inválido ($kind); usando a voz automática',
        );
        return const AutomaticVoice();
    }
  }

  double _readRate(SharedPreferences prefs, double fallback) {
    final value = _read<double>(prefs, _rate);
    if (value == null) return fallback;
    if (value.isNaN ||
        value < AppSettings.minRate ||
        value > AppSettings.maxRate) {
      logger.warn('Velocidade salva fora da faixa ($value); ajustando');
    }
    return value;
  }

  PlaybackMode _readMode(SharedPreferences prefs, PlaybackMode fallback) {
    final value = _read<String>(prefs, _mode);
    if (value == null) return fallback;
    for (final mode in PlaybackMode.values) {
      if (mode.name == value) return mode;
    }
    logger.warn('Modo de reprodução salvo inválido ($value); usando o padrão (${fallback.name})');
    return fallback;
  }

  Duration _readPause(SharedPreferences prefs, Duration fallback) {
    final value = _read<int>(prefs, _pauseMs);
    if (value == null) return fallback;
    if (value < 0 || value > AppSettings.maxPause.inMilliseconds) {
      logger.warn('Pausa salva fora da faixa (${value}ms); ajustando');
    }
    return Duration(milliseconds: value);
  }

  /// Lê um valor do tipo esperado; se for de outro tipo, registra e devolve nulo.
  T? _read<T>(SharedPreferences prefs, String key) {
    final value = prefs.get(key);
    if (value == null) return null;
    if (value is T) return value as T;
    logger.warn('Valor salvo de "$key" com tipo inesperado; usando o padrão');
    return null;
  }
}
