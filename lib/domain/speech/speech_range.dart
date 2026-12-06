/// Trecho do texto que o motor de voz está lendo agora: posições `[start, end)`
/// em caracteres do texto enviado à voz.
class SpeechRange {
  const SpeechRange(this.start, this.end)
    : assert(start >= 0 && end >= start, 'Trecho inválido');

  final int start;
  final int end;

  bool get isEmpty => end == start;

  /// Ajusta o trecho a um texto de [length] caracteres (a voz pode informar
  /// posições além do fim). Nulo quando não sobra nada para destacar.
  SpeechRange? clampedTo(int length) {
    final safeStart = start.clamp(0, length);
    final safeEnd = end.clamp(safeStart, length);
    return safeEnd == safeStart ? null : SpeechRange(safeStart, safeEnd);
  }

  @override
  bool operator ==(Object other) =>
      other is SpeechRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'SpeechRange($start, $end)';
}
