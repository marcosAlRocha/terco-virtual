import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:terco_virtual/domain/logging/logger.dart';
import 'package:terco_virtual/domain/speech/speaker.dart';
import 'package:terco_virtual/domain/speech/speaker_state.dart';
import 'package:terco_virtual/domain/speech/speech_rate.dart';
import 'package:terco_virtual/domain/speech/speech_range.dart';
import 'package:terco_virtual/domain/speech/voice.dart';

/// [Speaker] sobre a voz nativa do aparelho, via `flutter_tts`.
///
/// Esta é a única classe que conhece o plugin.
///
/// Importante: `awaitSpeakCompletion` NÃO é ativado. No Android, com ele
/// ligado o plugin descarta a fala nova enquanto outra está em andamento;
/// desligado (padrão), o modo de fila é `QUEUE_FLUSH` e a fala nova
/// substitui a anterior, como o contrato do [Speaker] exige.
class FlutterTtsSpeaker implements Speaker {
  FlutterTtsSpeaker({required this._tts, required this._logger});

  final FlutterTts _tts;
  final Logger _logger;
  // Estados, conclusões e progresso saem do mesmo controlador, para chegarem na ordem em
  // que aconteceram (fluxos de controladores diferentes não garantem ordem).
  static const _completed = Object();
  final _events = StreamController<Object>.broadcast();
  SpeakerState _state = SpeakerState.idle;

  @override
  SpeakerState get state => _state;

  @override
  Stream<SpeakerState> get stateChanges =>
      _events.stream.where((e) => e is SpeakerState).cast<SpeakerState>();

  @override
  Stream<void> get completions =>
      _events.stream.where((e) => identical(e, _completed));

  @override
  Stream<SpeechRange> get progress =>
      _events.stream.where((e) => e is SpeechRange).cast<SpeechRange>();

  @override
  Future<void> initialize() async {
    try {
      _tts.setStartHandler(() => _setState(SpeakerState.speaking));
      _tts.setCompletionHandler(() {
        _setState(SpeakerState.idle);
        // Só o término natural vale; o cancelamento tem o seu próprio evento.
        if (_state != SpeakerState.unavailable && !_events.isClosed) {
          _events.add(_completed);
        }
      });
      _tts.setProgressHandler((text, start, end, word) {
        if (start < 0 || end <= start || _events.isClosed) return;
        _events.add(SpeechRange(start, end));
      });
      _tts.setCancelHandler(() => _setState(SpeakerState.idle));
      _tts.setErrorHandler((message) {
        _logger.error('Erro na síntese de voz: $message');
        _setState(SpeakerState.idle);
      });

      final voices = await _readVoices();
      if (voices.isEmpty) {
        _markUnavailable('Nenhuma voz de síntese disponível no aparelho');
        return;
      }
      _setState(SpeakerState.idle, recover: true);
    } catch (error, stack) {
      _markUnavailable('Falha ao iniciar a voz', error: error, stack: stack);
    }
  }

  @override
  Future<List<Voice>> availableVoices() async {
    try {
      return await _readVoices();
    } catch (error, stack) {
      _markUnavailable('Falha ao listar as vozes', error: error, stack: stack);
      return const [];
    }
  }

  @override
  Future<void> setVoice(Voice? voice) async {
    if (_state == SpeakerState.unavailable) return;
    try {
      if (voice == null) {
        await _tts.clearVoice();
      } else {
        await _tts.setVoice({'name': voice.name, 'locale': voice.locale});
      }
    } catch (error, stack) {
      _logger.warn(
        'Não foi possível usar a voz $voice; voltando à voz padrão',
        error: error,
        stackTrace: stack,
      );
      try {
        await _tts.clearVoice();
      } catch (fallbackError, fallbackStack) {
        _markUnavailable(
          'Falha ao voltar à voz padrão',
          error: fallbackError,
          stack: fallbackStack,
        );
      }
    }
  }

  @override
  Future<void> setRate(double rate) async {
    final safe = SpeechRate.sanitize(rate);
    if (safe != rate) {
      _logger.warn('Velocidade $rate fora da faixa; usando $safe');
    }
    if (_state == SpeakerState.unavailable) return;
    try {
      await _tts.setSpeechRate(safe);
    } catch (error, stack) {
      _logger.warn(
        'Não foi possível definir a velocidade',
        error: error,
        stackTrace: stack,
      );
    }
  }

  @override
  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;
    if (_state == SpeakerState.unavailable) {
      _logger.warn('Voz indisponível; o texto não será falado');
      return;
    }
    try {
      final result = await _tts.speak(text);
      if (result == 0) {
        _logger.warn('O motor de voz recusou a fala');
      }
    } catch (error, stack) {
      _markUnavailable('Falha ao falar', error: error, stack: stack);
    }
  }

  @override
  Future<void> stop() async {
    if (_state == SpeakerState.unavailable) return;
    try {
      await _tts.stop();
      _setState(SpeakerState.idle);
    } catch (error, stack) {
      _logger.warn(
        'Falha ao interromper a fala',
        error: error,
        stackTrace: stack,
      );
    }
  }

  @override
  Future<void> dispose() async {
    await _events.close();
  }

  Future<List<Voice>> _readVoices() async {
    final raw = await _tts.getVoices;
    if (raw is! List) return const [];
    final voices = <Voice>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final name = item['name']?.toString();
      final locale = item['locale']?.toString();
      if (name == null || locale == null) continue;
      final features = (item['features']?.toString() ?? '').split('\t');
      voices.add(
        Voice(
          name: name,
          locale: locale,
          requiresNetwork: item['network_required']?.toString() == '1',
          // KEY_FEATURE_NOT_INSTALLED do Android: a voz ainda não foi baixada.
          isInstalled: !features.contains('notInstalled'),
        ),
      );
    }
    return voices;
  }

  void _markUnavailable(String message, {Object? error, StackTrace? stack}) {
    _logger.error(message, error: error, stackTrace: stack);
    _setState(SpeakerState.unavailable, recover: true);
  }

  /// Uma vez indisponível, só [initialize] (com `recover`) tira o estado.
  void _setState(SpeakerState next, {bool recover = false}) {
    if (_state == next) return;
    if (_state == SpeakerState.unavailable && !recover) return;
    _state = next;
    if (!_events.isClosed) _events.add(next);
  }
}
