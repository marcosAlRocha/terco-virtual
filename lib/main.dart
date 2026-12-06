import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:terco_virtual/application/rosary_controller.dart';
import 'package:terco_virtual/application/settings_controller.dart';
import 'package:terco_virtual/bootstrap.dart';
import 'package:terco_virtual/data/about/package_info_app_info_provider.dart';
import 'package:terco_virtual/data/logging/console_logger.dart';
import 'package:terco_virtual/data/settings/shared_preferences_settings_repository.dart';
import 'package:terco_virtual/data/speech/flutter_tts_speaker.dart';
import 'package:terco_virtual/domain/rosary/clock.dart';
import 'package:terco_virtual/domain/rosary/mystery_of_the_day.dart';
import 'package:terco_virtual/domain/speech/voice_selector.dart';
import 'package:terco_virtual/presentation/app.dart';
import 'package:terco_virtual/presentation/screens/splash_screen.dart';

void main() {
  final logger = ConsoleLogger();
  bootstrap(
    logger: logger,
    appBuilder: () {
      final speaker = FlutterTtsSpeaker(tts: FlutterTts(), logger: logger);
      final settings = SettingsController(
        repository: SharedPreferencesSettingsRepository(logger: logger),
        speaker: speaker,
        voiceSelector: VoiceSelector(logger),
        logger: logger,
      );
      final controller = RosaryController(
        speaker: speaker,
        preferences: settings,
        mysteryOfTheDay: const MysteryOfTheDay(SystemClock()),
        logger: logger,
      );
      // A voz é preparada em segundo plano, com as preferências salvas; o app
      // abre sem esperar por ela.
      unawaited(() async {
        await settings.start();
        await controller.start();
      }());
      return TercoApp(
        controller: controller,
        settings: settings,
        appInfo: PackageInfoAppInfoProvider(logger: logger),
        splashDuration: SplashGate.defaultDuration,
      );
    },
  );
}
