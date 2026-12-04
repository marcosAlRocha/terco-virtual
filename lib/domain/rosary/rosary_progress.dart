import 'package:terco_virtual/domain/rosary/rosary_step.dart';

/// Progresso imutável na reza do terço. Cada operação devolve um novo valor.
class RosaryProgress {
  RosaryProgress(List<RosaryStep> steps, {this.index = 0})
    : steps = List.unmodifiable(steps) {
    if (steps.isEmpty) {
      throw ArgumentError.value(steps, 'steps', 'Não pode ser vazio');
    }
    if (index < 0 || index >= steps.length) {
      throw RangeError.index(index, steps, 'index');
    }
  }

  final List<RosaryStep> steps;
  final int index;

  RosaryStep get current => steps[index];

  bool get isFirst => index == 0;

  bool get isLast => index == steps.length - 1;

  /// Fração concluída, de 0 (primeiro passo) a 1 (último passo).
  double get fraction => steps.length == 1 ? 1 : index / (steps.length - 1);

  /// Avança um passo; no último passo, devolve o próprio progresso.
  RosaryProgress next() =>
      isLast ? this : RosaryProgress(steps, index: index + 1);

  /// Volta um passo; no primeiro passo, devolve o próprio progresso.
  RosaryProgress previous() =>
      isFirst ? this : RosaryProgress(steps, index: index - 1);

  RosaryProgress restart() => isFirst ? this : RosaryProgress(steps);
}
