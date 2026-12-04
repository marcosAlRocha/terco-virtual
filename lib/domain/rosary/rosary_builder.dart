import 'package:terco_virtual/domain/rosary/mystery_set.dart';
import 'package:terco_virtual/domain/rosary/prayers.dart';
import 'package:terco_virtual/domain/rosary/rosary_step.dart';

/// Monta a sequência completa de passos do terço para um [MysterySet].
///
/// São 81 passos (83 com a introdução opcional) distribuídos em 59 contas
/// físicas: 4 iniciais (Pai-Nosso e 3 Ave-Marias) e 5 dezenas de 11.
class RosaryBuilder {
  const RosaryBuilder();

  static const totalBeads = 59;
  static const _decades = 5;
  static const _aveMariasPerDecade = 10;
  static const _ordinals = [
    'primeiro',
    'segundo',
    'terceiro',
    'quarto',
    'quinto',
  ];

  List<RosaryStep> build(MysterySet set, {bool includeIntroduction = false}) {
    final steps = <RosaryStep>[];
    var nextBead = 0;

    void add(
      StepKind kind,
      String title,
      String text, {
      int? bead,
      int? decade,
    }) {
      steps.add(
        RosaryStep(
          kind: kind,
          title: title,
          text: text,
          beadIndex: bead,
          decade: decade,
        ),
      );
    }

    int? lastBead() => nextBead == 0 ? null : nextBead - 1;

    if (includeIntroduction) {
      add(
        StepKind.oracaoPreparatoria,
        'Oração Preparatória',
        Prayers.oracaoPreparatoria,
      );
      add(StepKind.oferecimento, 'Oferecimento', Prayers.oferecimento);
    }

    add(StepKind.sinalDaCruz, 'Sinal da Cruz', Prayers.sinalDaCruzInicial);
    add(StepKind.creio, 'Creio', Prayers.creio);
    add(StepKind.paiNosso, 'Pai-Nosso', Prayers.paiNosso, bead: nextBead++);
    for (var i = 0; i < 3; i++) {
      add(StepKind.aveMaria, 'Ave-Maria', Prayers.aveMaria, bead: nextBead++);
    }
    add(StepKind.gloria, 'Glória', Prayers.gloria, bead: lastBead());
    add(StepKind.omeuJesus, 'Ó meu Jesus', Prayers.omeuJesus, bead: lastBead());

    for (var d = 0; d < _decades; d++) {
      final decade = d + 1;
      add(
        StepKind.anuncioDoMisterio,
        '$decadeº mistério ${set.singular}',
        'Neste ${_ordinals[d]} mistério ${set.singular}, contemplamos: '
            '${set.mysteries[d]}',
        bead: nextBead,
        decade: decade,
      );
      add(
        StepKind.paiNosso,
        'Pai-Nosso',
        Prayers.paiNosso,
        bead: nextBead++,
        decade: decade,
      );
      for (var i = 0; i < _aveMariasPerDecade; i++) {
        add(
          StepKind.aveMaria,
          'Ave-Maria',
          Prayers.aveMaria,
          bead: nextBead++,
          decade: decade,
        );
      }
      add(
        StepKind.gloria,
        'Glória',
        Prayers.gloria,
        bead: lastBead(),
        decade: decade,
      );
      add(
        StepKind.omeuJesus,
        'Ó meu Jesus',
        Prayers.omeuJesus,
        bead: lastBead(),
        decade: decade,
      );
    }

    add(
      StepKind.agradecimento,
      'Agradecimento',
      Prayers.agradecimento,
      bead: lastBead(),
    );
    add(
      StepKind.salveRainha,
      'Salve Rainha',
      Prayers.salveRainha,
      bead: lastBead(),
    );
    add(
      StepKind.sinalDaCruz,
      'Sinal da Cruz',
      Prayers.sinalDaCruzFinal,
      bead: lastBead(),
    );

    return List.unmodifiable(steps);
  }
}
