/// Como o terço avança.
enum PlaybackMode {
  /// O usuário avança; com a leitura ligada, cada passo novo é falado.
  manual,

  /// Ao terminar a fala de um passo, o app espera uma pausa e avança sozinho.
  automatic,
}
