import 'package:terco_virtual/domain/rosary/clock.dart';
import 'package:terco_virtual/domain/rosary/mystery_set.dart';

/// Regra do dia: qual conjunto de mistérios se reza em cada dia da semana.
///
/// Gozosos: segunda e sábado; Luminosos: quinta; Dolorosos: terça e sexta;
/// Gloriosos: quarta e domingo.
class MysteryOfTheDay {
  const MysteryOfTheDay(this._clock);

  final Clock _clock;

  MysterySet today() => forWeekday(_clock.now().weekday);

  /// [weekday] segue [DateTime.monday] (1) a [DateTime.sunday] (7).
  static MysterySet forWeekday(int weekday) => switch (weekday) {
    DateTime.monday || DateTime.saturday => MysterySet.gozosos,
    DateTime.thursday => MysterySet.luminosos,
    DateTime.tuesday || DateTime.friday => MysterySet.dolorosos,
    DateTime.wednesday || DateTime.sunday => MysterySet.gloriosos,
    _ => throw ArgumentError.value(weekday, 'weekday', 'Esperado de 1 a 7'),
  };
}
