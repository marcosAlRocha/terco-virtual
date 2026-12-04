import 'package:flutter_tts/flutter_tts.dart';
import 'package:terco_virtual/application/rosary_controller.dart';
import 'package:terco_virtual/bootstrap.dart';
import 'package:terco_virtual/data/logging/console_logger.dart';
import 'package:terco_virtual/data/speech/flutter_tts_speaker.dart';
import 'package:terco_virtual/domain/rosary/clock.dart';
import 'package:terco_virtual/domain/rosary/mystery_of_the_day.dart';
import 'package:terco_virtual/domain/speech/voice_selector.dart';
import 'package:terco_virtual/presentation/app.dart';

void main() {
  final logger = ConsoleLogger();
  bootstrap(
    logger: logger,
    appBuilder: () {
      final controller = RosaryController(
        speaker: FlutterTtsSpeaker(tts: FlutterTts(), logger: logger),
        voiceSelector: VoiceSelector(logger),
        mysteryOfTheDay: const MysteryOfTheDay(SystemClock()),
        logger: logger,
      );
      // A voz é preparada em segundo plano; o app abre sem esperar por ela.
      controller.start();
      return TercoApp(controller: controller);
    },
  );
}
