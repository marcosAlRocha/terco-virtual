import 'dart:async';

import 'package:terco_virtual/domain/speech/speaker.dart';
import 'package:terco_virtual/domain/speech/speaker_state.dart';
import 'package:terco_virtual/domain/speech/speech_rate.dart';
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

  final _controller = StreamController<SpeakerState>.broadcast();
  SpeakerState _state = SpeakerState.idle;

  @override
  SpeakerState get state => _state;

  @override
  Stream<SpeakerState> get stateChanges => _controller.stream;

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
    _emit(SpeakerState.speaking);
  }

  @override
  Future<void> stop() async {
    stopCount++;
    current = null;
    if (_state != SpeakerState.unavailable) _emit(SpeakerState.idle);
  }

  /// Simula o fim natural da fala.
  void finishSpeaking() {
    current = null;
    if (_state == SpeakerState.speaking) _emit(SpeakerState.idle);
  }

  @override
  Future<void> dispose() => _controller.close();

  void _emit(SpeakerState next) {
    if (_state == next) return;
    _state = next;
    _controller.add(next);
  }
}
