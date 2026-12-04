/// Faixa válida da velocidade de fala: de 0,0 (mais lenta) a 1,0 (mais rápida).
abstract final class SpeechRate {
  static const double min = 0.0;
  static const double max = 1.0;

  /// Velocidade normal no motor de voz do Android.
  static const double normal = 0.5;

  /// Valores fora da faixa (ou NaN) caem em um valor seguro.
  static double sanitize(double rate) {
    if (rate.isNaN) return normal;
    return rate.clamp(min, max).toDouble();
  }
}
