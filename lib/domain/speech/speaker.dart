import 'package:terco_virtual/domain/speech/speaker_state.dart';
import 'package:terco_virtual/domain/speech/speech_range.dart';
import 'package:terco_virtual/domain/speech/voice.dart';

/// Contrato de síntese de voz.
///
/// Regras do contrato:
/// - **Sem fila:** [speak] interrompe qualquer fala em andamento.
/// - **Nunca lança:** falhas do motor de voz (sem TTS, voz removida) viram o
///   estado [SpeakerState.unavailable] e são registradas em log, para o app
///   continuar em modo só texto.
abstract interface class Speaker {
  SpeakerState get state;

  /// Emite a cada mudança de [state].
  Stream<SpeakerState> get stateChanges;

  /// Emite quando uma fala **termina sozinha**. Nunca emite quando a fala é
  /// interrompida ([stop] ou uma nova fala): é o que permite avançar sozinho
  /// para o próximo passo sem confundir fim com cancelamento.
  Stream<void> get completions;

  /// Emite o trecho do texto que está sendo lido, palavra a palavra, enquanto
  /// a fala acontece. Nem todo motor informa o progresso: sem ele, o fluxo
  /// simplesmente não emite e a fala segue normalmente.
  Stream<SpeechRange> get progress;

  /// Prepara o motor de voz. Pode ser chamado de novo para tentar recuperar
  /// um motor que ficou [SpeakerState.unavailable].
  Future<void> initialize();

  Future<List<Voice>> availableVoices();

  /// Define a voz; `null` volta para a voz padrão do aparelho.
  Future<void> setVoice(Voice? voice);

  /// Velocidade de 0,0 a 1,0 (ver `SpeechRate`).
  Future<void> setRate(double rate);

  /// Fala [text], interrompendo a fala anterior.
  Future<void> speak(String text);

  Future<void> stop();

  Future<void> dispose();
}
