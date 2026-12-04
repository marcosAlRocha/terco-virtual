import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/application/rosary_controller.dart';
import 'package:terco_virtual/data/logging/console_logger.dart';
import 'package:terco_virtual/domain/logging/logger.dart';
import 'package:terco_virtual/domain/rosary/clock.dart';
import 'package:terco_virtual/domain/rosary/mystery_of_the_day.dart';
import 'package:terco_virtual/domain/speech/voice_selector.dart';
import 'package:terco_virtual/presentation/app.dart';

import 'fake_speaker.dart';

/// Relógio fixo para os testes.
class FixedClock implements Clock {
  const FixedClock(this._now);

  final DateTime _now;

  @override
  DateTime now() => _now;
}

/// Segunda-feira: mistérios gozosos.
final monday = DateTime(2026, 12, 7);

RosaryController buildController(
  FakeSpeaker speaker, {
  DateTime? now,
  Logger? logger,
  Duration speakingDebounce = Duration.zero,
}) {
  final log = logger ?? ConsoleLogger(minLevel: LogLevel.error);
  return RosaryController(
    speaker: speaker,
    voiceSelector: VoiceSelector(log),
    mysteryOfTheDay: MysteryOfTheDay(FixedClock(now ?? monday)),
    logger: log,
    speakingDebounce: speakingDebounce,
  );
}

/// Desliga a animação do brilho para `pumpAndSettle` terminar.
void disableAnimations(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

Future<void> pumpApp(WidgetTester tester, RosaryController controller) async {
  disableAnimations(tester);
  await tester.pumpWidget(TercoApp(controller: controller));
  await tester.pumpAndSettle();
}
