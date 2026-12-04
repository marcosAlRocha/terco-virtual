import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/domain/rosary/mystery_set.dart';
import 'package:terco_virtual/domain/rosary/rosary_builder.dart';
import 'package:terco_virtual/domain/rosary/rosary_progress.dart';
import 'package:terco_virtual/domain/rosary/rosary_step.dart';

void main() {
  final steps = const RosaryBuilder().build(MysterySet.gozosos);

  group('RosaryProgress', () {
    test('começa no primeiro passo', () {
      final progress = RosaryProgress(steps);

      expect(progress.index, 0);
      expect(progress.current, same(steps.first));
      expect(progress.isFirst, isTrue);
      expect(progress.isLast, isFalse);
      expect(progress.fraction, 0);
    });

    test('next devolve novo progresso sem alterar o original', () {
      final start = RosaryProgress(steps);

      final moved = start.next();

      expect(moved.index, 1);
      expect(start.index, 0);
      expect(moved.current, same(steps[1]));
    });

    test('previous volta um passo', () {
      final progress = RosaryProgress(steps, index: 5).previous();

      expect(progress.index, 4);
    });

    test('previous no primeiro passo não faz nada', () {
      final start = RosaryProgress(steps);

      expect(start.previous(), same(start));
    });

    test('next no último passo não faz nada', () {
      final last = RosaryProgress(steps, index: steps.length - 1);

      expect(last.isLast, isTrue);
      expect(last.next(), same(last));
      expect(last.fraction, 1);
    });

    test('restart volta ao primeiro passo', () {
      final progress = RosaryProgress(steps, index: 30).restart();

      expect(progress.index, 0);
      expect(progress.isFirst, isTrue);
    });

    test('restart no primeiro passo devolve o mesmo progresso', () {
      final start = RosaryProgress(steps);

      expect(start.restart(), same(start));
    });

    test('percorrer todos os passos termina no último', () {
      var progress = RosaryProgress(steps);
      var visited = 1;
      while (!progress.isLast) {
        progress = progress.next();
        visited++;
      }

      expect(visited, steps.length);
      expect(progress.current.kind, StepKind.sinalDaCruz);
    });

    test('rejeita lista vazia e índice inválido', () {
      expect(() => RosaryProgress(const []), throwsArgumentError);
      expect(() => RosaryProgress(steps, index: -1), throwsRangeError);
      expect(
        () => RosaryProgress(steps, index: steps.length),
        throwsRangeError,
      );
    });

    test('fraction com um único passo é 1', () {
      final single = RosaryProgress([steps.first]);

      expect(single.fraction, 1);
      expect(single.isFirst && single.isLast, isTrue);
    });
  });
}
