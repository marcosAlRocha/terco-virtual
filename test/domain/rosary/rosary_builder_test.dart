import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/domain/rosary/mystery_set.dart';
import 'package:terco_virtual/domain/rosary/prayers.dart';
import 'package:terco_virtual/domain/rosary/rosary_builder.dart';
import 'package:terco_virtual/domain/rosary/rosary_step.dart';

void main() {
  const builder = RosaryBuilder();

  group('MysterySet', () {
    test('cada conjunto tem 5 mistérios não vazios', () {
      for (final set in MysterySet.values) {
        expect(set.mysteries, hasLength(5), reason: set.label);
        expect(set.mysteries.every((m) => m.isNotEmpty), isTrue);
      }
    });
  });

  group('RosaryBuilder', () {
    test('tem 81 passos, ou 83 com a introdução opcional', () {
      expect(builder.build(MysterySet.gozosos), hasLength(81));
      expect(
        builder.build(MysterySet.gozosos, includeIntroduction: true),
        hasLength(83),
      );
    });

    test('usa exatamente 59 contas físicas, de 0 a 58', () {
      final steps = builder.build(MysterySet.gloriosos);

      final beads = steps.map((s) => s.beadIndex).whereType<int>().toSet();

      expect(beads, {for (var i = 0; i < 59; i++) i});
      expect(RosaryBuilder.totalBeads, 59);
    });

    test('cada conta de oração própria aparece uma vez', () {
      final steps = builder.build(MysterySet.dolorosos);

      final own = steps.where(
        (s) => s.kind == StepKind.aveMaria || s.kind == StepKind.paiNosso,
      );

      expect(own, hasLength(4 + 55));
      expect(own.map((s) => s.beadIndex).toSet(), hasLength(59));
    });

    test('segue a ordem exata do terço', () {
      final kinds = builder
          .build(MysterySet.gozosos)
          .map((s) => s.kind)
          .toList();

      final decade = [
        StepKind.anuncioDoMisterio,
        StepKind.paiNosso,
        ...List.filled(10, StepKind.aveMaria),
        StepKind.gloria,
        StepKind.omeuJesus,
      ];
      final expected = [
        StepKind.sinalDaCruz,
        StepKind.creio,
        StepKind.paiNosso,
        ...List.filled(3, StepKind.aveMaria),
        StepKind.gloria,
        StepKind.omeuJesus,
        for (var i = 0; i < 5; i++) ...decade,
        StepKind.agradecimento,
        StepKind.salveRainha,
        StepKind.sinalDaCruz,
      ];

      expect(kinds, expected);
    });

    test('a introdução opcional vem antes do Sinal da Cruz', () {
      final steps = builder.build(
        MysterySet.gozosos,
        includeIntroduction: true,
      );

      expect(steps[0].kind, StepKind.oracaoPreparatoria);
      expect(steps[1].kind, StepKind.oferecimento);
      expect(steps[2].kind, StepKind.sinalDaCruz);
      expect(steps[0].beadIndex, isNull);
      expect(steps[1].beadIndex, isNull);
    });

    test('cruz e Creio ficam sem conta; o Pai-Nosso inicial usa a conta 0', () {
      final steps = builder.build(MysterySet.gozosos);

      expect(steps[0].beadIndex, isNull);
      expect(steps[1].beadIndex, isNull);
      expect(steps[2].beadIndex, 0);
      expect(steps[5].beadIndex, 3);
      // Glória e Ó meu Jesus iniciais herdam a última Ave-Maria.
      expect(steps[6].beadIndex, 3);
      expect(steps[7].beadIndex, 3);
    });

    test('anúncio compartilha a conta do Pai-Nosso da dezena', () {
      final steps = builder.build(MysterySet.gozosos);

      final announcements = steps.where(
        (s) => s.kind == StepKind.anuncioDoMisterio,
      );
      for (final a in announcements) {
        final next = steps[steps.indexOf(a) + 1];
        expect(next.kind, StepKind.paiNosso);
        expect(a.beadIndex, next.beadIndex);
      }
    });

    test('anúncios usam os títulos do conjunto e numeram as dezenas', () {
      final steps = builder.build(MysterySet.luminosos);

      final announcements = steps
          .where((s) => s.kind == StepKind.anuncioDoMisterio)
          .toList();

      expect(announcements.map((s) => s.decade), [1, 2, 3, 4, 5]);
      expect(
        announcements.first.text,
        'Neste primeiro mistério luminoso, contemplamos: '
        'O batismo de Jesus no Rio Jordão',
      );
      expect(announcements.last.text, contains('A instituição da Eucaristia'));
      expect(announcements.last.title, '5º mistério luminoso');
    });

    test('cada dezena tem 14 passos e 11 contas', () {
      final steps = builder.build(MysterySet.gozosos);

      for (var d = 1; d <= 5; d++) {
        final decadeSteps = steps.where((s) => s.decade == d).toList();
        expect(decadeSteps, hasLength(14));
        expect(
          decadeSteps
              .where(
                (s) =>
                    s.kind == StepKind.aveMaria || s.kind == StepKind.paiNosso,
              )
              .length,
          11,
        );
      }
    });

    test('o final herda a última conta e usa o Sinal da Cruz final', () {
      final steps = builder.build(MysterySet.gozosos);

      final tail = steps.sublist(steps.length - 3);

      expect(tail.map((s) => s.beadIndex), [58, 58, 58]);
      expect(tail.last.text, Prayers.sinalDaCruzFinal);
    });

    test('a lista devolvida é imutável', () {
      final steps = builder.build(MysterySet.gozosos);

      expect(() => steps.add(steps.first), throwsUnsupportedError);
    });

    test('todo passo tem título e texto', () {
      for (final set in MysterySet.values) {
        for (final step in builder.build(set, includeIntroduction: true)) {
          expect(step.title, isNotEmpty);
          expect(step.text, isNotEmpty);
        }
      }
    });
  });
}
