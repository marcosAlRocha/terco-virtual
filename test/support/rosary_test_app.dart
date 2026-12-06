import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/application/rosary_controller.dart';
import 'package:terco_virtual/application/settings_controller.dart';
import 'package:terco_virtual/data/logging/console_logger.dart';
import 'package:terco_virtual/domain/about/app_info.dart';
import 'package:terco_virtual/domain/logging/logger.dart';
import 'package:terco_virtual/domain/rosary/clock.dart';
import 'package:terco_virtual/domain/rosary/mystery_of_the_day.dart';
import 'package:terco_virtual/domain/settings/app_settings.dart';
import 'package:terco_virtual/domain/settings/playback_preferences.dart';
import 'package:terco_virtual/domain/settings/settings_repository.dart';
import 'package:terco_virtual/domain/speech/voice_selector.dart';
import 'package:terco_virtual/presentation/app.dart';

import 'fake_speaker.dart';

/// Dados do app fixos para os testes.
class FakeAppInfoProvider implements AppInfoProvider {
  const FakeAppInfoProvider([
    this.info = const AppInfo(version: '1.2.3', buildNumber: '45'),
  ]);

  final AppInfo info;

  @override
  Future<AppInfo> load() async => info;
}

/// Relógio fixo para os testes.
class FixedClock implements Clock {
  const FixedClock(this._now);

  final DateTime _now;

  @override
  DateTime now() => _now;
}

/// Segunda-feira: mistérios gozosos.
final monday = DateTime(2026, 12, 7);

/// Preferências de reprodução editáveis direto nos testes.
class FakePreferences implements PlaybackPreferences {
  @override
  bool autoAdvance = false;

  @override
  Duration pauseBetweenPrayers = Duration.zero;
}

/// Repositório em memória: guarda o último valor salvo e conta os `save`.
class InMemorySettingsRepository implements SettingsRepository {
  InMemorySettingsRepository([this.stored = const AppSettings()]);

  AppSettings stored;
  int saves = 0;

  @override
  Future<AppSettings> load() async => stored;

  @override
  Future<void> save(AppSettings settings) async {
    stored = settings;
    saves++;
  }
}

RosaryController buildController(
  FakeSpeaker speaker, {
  DateTime? now,
  Logger? logger,
  PlaybackPreferences? preferences,
  Duration speakingDebounce = Duration.zero,
}) {
  final log = logger ?? ConsoleLogger(minLevel: LogLevel.error);
  return RosaryController(
    speaker: speaker,
    preferences: preferences ?? FakePreferences(),
    mysteryOfTheDay: MysteryOfTheDay(FixedClock(now ?? monday)),
    logger: log,
    speakingDebounce: speakingDebounce,
  );
}

SettingsController buildSettings(
  FakeSpeaker speaker, {
  InMemorySettingsRepository? repository,
  Logger? logger,
}) {
  final log = logger ?? ConsoleLogger(minLevel: LogLevel.error);
  return SettingsController(
    repository: repository ?? InMemorySettingsRepository(),
    speaker: speaker,
    voiceSelector: VoiceSelector(log),
    logger: log,
  );
}

/// Desliga a animação do brilho para `pumpAndSettle` terminar.
void disableAnimations(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

Future<void> pumpApp(
  WidgetTester tester,
  RosaryController controller, {
  SettingsController? settings,
}) async {
  disableAnimations(tester);
  final resolved = settings ?? buildSettings(FakeSpeaker());
  addTearDown(resolved.dispose);
  await tester.pumpWidget(
    TercoApp(
      controller: controller,
      settings: resolved,
      appInfo: const FakeAppInfoProvider(),
    ),
  );
  await tester.pumpAndSettle();
}
