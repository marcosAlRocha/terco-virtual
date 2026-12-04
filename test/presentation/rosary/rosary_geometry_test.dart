import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/presentation/rosary/rosary_geometry.dart';

void main() {
  const sizes = {
    'celular em pé': Size(360, 360),
    'área alta e estreita': Size(300, 900),
    'paisagem': Size(800, 360),
    'muito larga': Size(900, 300),
    'pequena': Size(200, 200),
    'tablet': Size(1000, 1000),
  };

  for (final entry in sizes.entries) {
    group(entry.key, () {
      final g = RosaryGeometry.fit(entry.value);

      test('tem as 59 contas, com raios', () {
        expect(g.beads, hasLength(RosaryGeometry.beadCount));
        expect(g.radii, hasLength(RosaryGeometry.beadCount));
        expect(RosaryGeometry.beadCount, 59);
        expect(g.unit, greaterThan(0));
      });

      test('contas, medalha e cruz cabem dentro da área', () {
        final bounds = Offset.zero & entry.value;
        for (var i = 0; i < g.beads.length; i++) {
          final r = g.radii[i];
          final box = Rect.fromCircle(center: g.beads[i], radius: r);
          expect(
            bounds.inflate(0.5).contains(box.topLeft) &&
                bounds.inflate(0.5).contains(box.bottomRight),
            isTrue,
            reason: 'conta $i fora da área: $box em $bounds',
          );
        }
        final medal = Rect.fromCenter(
          center: g.medalCenter,
          width: g.medalSize.width,
          height: g.medalSize.height,
        );
        final cross = Rect.fromCenter(
          center: g.crossCenter,
          width: g.crossSize.width,
          height: g.crossSize.height,
        );
        for (final rect in [medal, cross]) {
          expect(bounds.inflate(0.5).contains(rect.topLeft), isTrue);
          expect(bounds.inflate(0.5).contains(rect.bottomRight), isTrue);
        }
      });

      test('nenhuma conta sobrepõe outra', () {
        for (var i = 0; i < g.beads.length; i++) {
          for (var j = i + 1; j < g.beads.length; j++) {
            final distance = (g.beads[i] - g.beads[j]).distance;
            expect(
              distance,
              greaterThanOrEqualTo((g.radii[i] + g.radii[j]) * 0.95),
              reason: 'contas $i e $j se sobrepõem',
            );
          }
        }
      });

      test('contas vizinhas do laço quase se tocam, sem se sobrepor', () {
        for (var i = RosaryGeometry.tailBeadCount; i < 58; i++) {
          final distance = (g.beads[i] - g.beads[i + 1]).distance;
          final touching = g.radii[i] + g.radii[i + 1];
          expect(
            distance,
            greaterThanOrEqualTo(touching * 0.97),
            reason: 'conta $i',
          );
          expect(
            distance,
            lessThanOrEqualTo(touching + g.unit * 0.2),
            reason: 'conta $i',
          );
        }
      });

      test('a cauda fica abaixo da medalha, em ordem, até a cruz', () {
        final ys = [for (var i = 0; i < 4; i++) g.beads[i].dy];
        expect(ys[3], greaterThan(g.medalCenter.dy));
        expect(ys[2], greaterThan(ys[3]));
        expect(ys[1], greaterThan(ys[2]));
        expect(ys[0], greaterThan(ys[1]));
        expect(g.crossCenter.dy, greaterThan(ys[0]));
        expect(g.beads[0].dx, g.medalCenter.dx);
      });

      test('as contas do Pai-Nosso são maiores que as das Ave-Marias', () {
        expect(g.radii[0], greaterThan(g.radii[1]));
        for (var decade = 0; decade < 5; decade++) {
          final start = RosaryGeometry.tailBeadCount + decade * 11;
          expect(g.radii[start], greaterThan(g.radii[start + 1]));
          expect(g.radii[start + 1], g.radii[start + 5]);
        }
      });

      test('o laço segue o sentido horário a partir da medalha', () {
        // A primeira conta do laço fica à esquerda e abaixo do centro.
        final first = g.beads[RosaryGeometry.tailBeadCount];
        expect(first.dx, lessThan(g.loopCenter.dx));
        // A metade do laço (conta ~27) fica perto do topo.
        final middle = g.beads[RosaryGeometry.tailBeadCount + 27];
        expect(middle.dy, lessThan(g.loopCenter.dy));
      });
    });
  }

  test('o espaçamento cresce com a área disponível', () {
    final small = RosaryGeometry.fit(const Size(200, 200));
    final large = RosaryGeometry.fit(const Size(400, 400));

    expect(large.unit, greaterThan(small.unit));
  });

  test('tamanho degenerado não lança e continua com 59 contas', () {
    final g = RosaryGeometry.fit(const Size(1, 1));

    expect(g.beads, hasLength(59));
    expect(g.unit, greaterThan(0));
    expect(g.beads.every((o) => o.dx.isFinite && o.dy.isFinite), isTrue);
  });

  test('o laço fica centrado horizontalmente', () {
    final g = RosaryGeometry.fit(const Size(360, 360));

    expect(g.loopCenter.dx, 180);
    expect(g.medalCenter.dx, 180);
    expect(g.loopRect.center.dx, closeTo(180, 0.001));
    // Contas em lados opostos do laço (simetria aproximada).
    final left = g.beads.map((o) => o.dx).reduce(math.min);
    final right = g.beads.map((o) => o.dx).reduce(math.max);
    expect((left + right) / 2, closeTo(180, g.unit));
  });
}
