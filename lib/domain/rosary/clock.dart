/// Fonte de data/hora injetável, para tornar testável tudo que depende do dia.
abstract interface class Clock {
  DateTime now();
}

/// [Clock] que devolve o horário real do aparelho.
class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}
