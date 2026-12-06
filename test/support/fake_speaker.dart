import 'dart:async';

import 'package:terco_virtual/domain/speech/speaker.dart';
import 'package:terco_virtual/domain/speech/speaker_state.dart';
import 'package:terco_virtual/domain/speech/speech_rate.dart';
import 'package:terco_virtual/domain/speech/speech_range.dart';
import 'package:terco_virtual/domain/speech/voice.dart';

/// [Speaker] em memória para testes (inclusive das telas das próximas tarefas).
///
/// Respeita o contrato: [speak] interrompe a fala anterior e nunca lança;
/// com [failOnSpeak] ligado, o estado vira [SpeakerState.unavailable].
class FakeSpeaker implements Speaker {
  FakeSpeaker({this.voices = const []});

  List<Voice> voices;
  bool failOnSpeak = false;

  /// Tudo que foi pedido para falar, em ordem.
  final spoken = <String>[];

  /// Texto da fala em andamento (a anterior é substituída).
  String? current;

  Voice? voice;
  double rate = SpeechRate.normal;
  int stopCount = 0;

  // Estados e conclusões saem do mesmo controlador, para chegarem na ordem em
  // que aconteceram, como no adaptador real.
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

  /// Simula o motor avisando qual trecho está sendo lido.
  void reportProgress(int start, int end) =>
      _events.add(SpeechRange(start, end));

  @override
  Future<void> initialize() async {}

  @override
  Future<List<Voice>> availableVoices() async => voices;

  @override
  Future<void> setVoice(Voice? voice) async => this.voice = voice;

  @override
  Future<void> setRate(double rate) async =>
      this.rate = SpeechRate.sanitize(rate);

  @override
  Future<void> speak(String text) async {
    if (text.trim().isEmpty || _state == SpeakerState.unavailable) return;
    if (failOnSpeak) {
      _emit(SpeakerState.unavailable);
      return;
    }
    spoken.add(text);
    current = text;
    // Como o motor real: trocar de fala cancela a anterior (idle) e começa a nova.
    if (_state == SpeakerState.speaking) _emit(SpeakerState.idle);
    _emit(SpeakerState.speaking);
  }

  @override
  Future<void> stop() async {
    stopCount++;
    current = null;
    if (_state != SpeakerState.unavailable) _emit(SpeakerState.idle);
  }

  /// Simula o fim natural da fala (emite `completions`, ao contrário de [stop]).
  void finishSpeaking() {
    final wasSpeaking = _state == SpeakerState.speaking;
    current = null;
    if (wasSpeaking) {
      _emit(SpeakerState.idle);
      _events.add(_completed);
    }
  }

  @override
  Future<void> dispose() => _events.close();

  void _emit(SpeakerState next) {
    if (_state == next) return;
    _state = next;
    _events.add(next);
  }
}
