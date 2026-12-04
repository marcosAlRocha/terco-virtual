/// O que o terço precisa saber das preferências para avançar sozinho.
///
/// Fica separado das demais configurações para o controle do terço depender
/// só do que usa, e poder ser testado com uma implementação simples.
abstract interface class PlaybackPreferences {
  /// Modo automático ligado.
  bool get autoAdvance;

  /// Espera entre o fim de uma fala e o início da próxima.
  Duration get pauseBetweenPrayers;
}
