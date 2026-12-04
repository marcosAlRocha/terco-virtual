import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/domain/rosary/clock.dart';
import 'package:terco_virtual/domain/rosary/mystery_of_the_day.dart';
import 'package:terco_virtual/domain/rosary/mystery_set.dart';

class _FixedClock implements Clock {
  _FixedClock(this._now);

  final DateTime _now;

  @override
  DateTime now() => _now;
}

void main() {
  // 2026-12-07 é uma segunda-feira.
  final monday = DateTime(2026, 12, 7);

  const expected = {
    DateTime.monday: MysterySet.gozosos,
    DateTime.tuesday: MysterySet.dolorosos,
    DateTime.wednesday: MysterySet.gloriosos,
    DateTime.thursday: MysterySet.luminosos,
    DateTime.friday: MysterySet.dolorosos,
    DateTime.saturday: MysterySet.gozosos,
    DateTime.sunday: MysterySet.gloriosos,
  };

  group('MysteryOfTheDay', () {
    for (final entry in expected.entries) {
      test('dia ${entry.key} reza ${entry.value.label}', () {
        final date = monday.add(Duration(days: entry.key - 1));
        expect(date.weekday, entry.key);

        final today = MysteryOfTheDay(_FixedClock(date)).today();

        expect(today, entry.value);
      });
    }

    test('weekday fora de 1 a 7 é rejeitado', () {
      expect(() => MysteryOfTheDay.forWeekday(0), throwsArgumentError);
      expect(() => MysteryOfTheDay.forWeekday(8), throwsArgumentError);
    });
  });

  test('SystemClock devolve um horário atual', () {
    final before = DateTime.now();
    final now = const SystemClock().now();
    final after = DateTime.now();

    expect(now.isBefore(before), isFalse);
    expect(now.isAfter(after), isFalse);
  });
}
