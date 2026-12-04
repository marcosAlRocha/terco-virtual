/// Estado do [Speaker].
enum SpeakerState {
  /// Pronto e sem falar.
  idle,

  /// Falando neste momento.
  speaking,

  /// Sem motor de voz utilizável: o app segue em modo só texto.
  unavailable,
}
