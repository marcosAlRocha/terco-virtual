import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:terco_virtual/domain/logging/logger.dart';
import 'package:terco_virtual/domain/settings/app_settings.dart';
import 'package:terco_virtual/domain/settings/playback_mode.dart';
import 'package:terco_virtual/domain/settings/playback_preferences.dart';
import 'package:terco_virtual/domain/settings/settings_repository.dart';
import 'package:terco_virtual/domain/settings/voice_choice.dart';
import 'package:terco_virtual/domain/speech/speaker.dart';
import 'package:terco_virtual/domain/speech/speaker_state.dart';
import 'package:terco_virtual/domain/speech/speech_rate.dart';
import 'package:terco_virtual/domain/speech/voice.dart';
import 'package:terco_virtual/domain/speech/voice_selector.dart';

/// Carrega, valida, aplica e salva as preferências do usuário.
///
/// Cada mudança é aplicada na hora ao [Speaker] e gravada no aparelho. Também
/// prepara a voz na abertura do app, usando a escolha salva.
class SettingsController extends ChangeNotifier implements PlaybackPreferences {
  SettingsController({
    required this._repository,
    required this._speaker,
    required this._voiceSelector,
    required this._logger,
  });

  /// Frase falada como amostra ao escolher voz ou velocidade.
  static const sampleText = 'Ave Maria, cheia de graça, o Senhor é convosco.';

  final SettingsRepository _repository;
  final Speaker _speaker;
  final VoiceSelector _voiceSelector;
  final Logger _logger;

  AppSettings _settings = const AppSettings();
  List<Voice> _voices = const [];
  Voice? _automaticVoice;
  Voice? _activeVoice;
  bool _voiceUnavailable = false;
  bool _disposed = false;
  StreamSubscription<SpeakerState>? _subscription;

  AppSettings get settings => _settings;

  /// Vozes locais instaladas no aparelho, de todos os idiomas. As que exigem
  /// internet são descartadas na leitura e nunca chegam à tela.
  List<Voice> get voices => _voices;

  /// Vozes em português, com pt-BR primeiro.
  List<Voice> get portugueseVoices {
    final list = _voices.where((v) => v.isPortuguese).toList();
    list.sort((a, b) {
      final byLanguage = (a.isBrazilianPortuguese ? 0 : 1).compareTo(
        b.isBrazilianPortuguese ? 0 : 1,
      );
      if (byLanguage != 0) return byLanguage;
      return a.name.compareTo(b.name);
    });
    return list;
  }

  /// Todas as vozes, na ordem mostrada na tela: português primeiro, depois as
  /// de outros idiomas. É a mesma ordem usada para numerar os rótulos.
  List<Voice> get orderedVoices => [
    ...portugueseVoices,
    ..._voices.where((v) => !v.isPortuguese),
  ];

  /// A voz que a opção "Automática" escolhe neste aparelho (nulo se não houver
  /// nenhuma em português).
  Voice? get automaticVoice => _automaticVoice;

  /// A voz realmente em uso (nulo = padrão do aparelho).
  Voice? get activeVoice => _activeVoice;

  /// Sem motor de voz: voz, velocidade e modo automático ficam indisponíveis.
  bool get voiceUnavailable => _voiceUnavailable;

  @override
  bool get autoAdvance => _settings.isAutomatic && !_voiceUnavailable;

  @override
  Duration get pauseBetweenPrayers => _settings.pauseBetweenPrayers;

  /// Prepara o motor de voz e aplica as preferências salvas.
  Future<void> start() async {
    _subscription ??= _speaker.stateChanges.listen(_onSpeakerState);
    _settings = (await _repository.load()).sanitized();
    await _prepareSpeaker();
    _logger.info('Configurações carregadas: $_settings');
    _notify();
  }

  /// Tenta de novo preparar o motor de voz (ex.: depois de instalar o TTS).
  Future<void> retryVoice() async {
    await _prepareSpeaker();
    _notify();
  }

  Future<void> selectVoice(VoiceChoice choice, {bool sample = true}) async {
    _settings = _settings.copyWith(voiceChoice: choice);
    await _applyVoice();
    _notify();
    await _save();
    if (sample) await playSample();
  }

  /// Muda a velocidade. Com `commit: false` só aplica (para o controle
  /// deslizante); com `commit: true` também salva.
  Future<void> setRate(double rate, {bool commit = true}) async {
    final safe = rate.isNaN
        ? SpeechRate.normal
        : rate.clamp(AppSettings.minRate, AppSettings.maxRate).toDouble();
    _settings = _settings.copyWith(rate: safe);
    await _speaker.setRate(safe);
    _notify();
    if (commit) await _save();
  }

  Future<void> setMode(PlaybackMode mode) async {
    _settings = _settings.copyWith(mode: mode);
    _notify();
    await _save();
  }

  Future<void> setPause(Duration pause, {bool commit = true}) async {
    _settings = _settings.copyWith(pauseBetweenPrayers: pause).sanitized();
    _notify();
    if (commit) await _save();
  }

  Future<void> resetToDefaults() async {
    _logger.info('Configurações restauradas para os padrões');
    _settings = const AppSettings();
    await _applyVoice();
    await _speaker.setRate(_settings.rate);
    _notify();
    await _save();
  }

  Future<void> playSample() async {
    if (_voiceUnavailable) return;
    await _speaker.speak(sampleText);
  }

  Future<void> _prepareSpeaker() async {
    await _speaker.initialize();
    _voiceUnavailable = _speaker.state == SpeakerState.unavailable;
    if (_voiceUnavailable) {
      _voices = const [];
      _automaticVoice = null;
      _activeVoice = null;
      return;
    }
    final all = await _speaker.availableVoices();
    _voices = all.where((voice) => voice.isUsableOffline).toList();
    final online = all.where((v) => v.isInstalled && v.requiresNetwork);
    if (online.isNotEmpty) {
      _logger.info('Vozes que exigem internet ignoradas: ${online.length}');
    }
    _automaticVoice = _voiceSelector.select(_voices);
    await _applyVoice();
    await _speaker.setRate(_settings.rate);
  }

  /// Aplica a escolha de voz ao [Speaker]. Uma voz salva que sumiu do aparelho
  /// cai na automática, sem apagar a escolha do usuário.
  Future<void> _applyVoice() async {
    final Voice? voice;
    switch (_settings.voiceChoice) {
      case AutomaticVoice():
        voice = _automaticVoice;
      case DeviceDefaultVoice():
        voice = null;
      case SpecificVoice(voice: final wanted):
        final found = _voices.where((v) => v == wanted).firstOrNull;
        if (found == null) {
          _logger.warn(
            'A voz salva $wanted não está mais disponível (ou exige internet); usando a automática',
          );
        }
        voice = found ?? _automaticVoice;
    }
    _activeVoice = voice;
    await _speaker.setVoice(voice);
  }

  Future<void> _save() => _repository.save(_settings);

  void _onSpeakerState(SpeakerState state) {
    if (state == SpeakerState.unavailable && !_voiceUnavailable) {
      _voiceUnavailable = true;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
