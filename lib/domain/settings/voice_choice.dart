import 'package:terco_virtual/domain/speech/voice.dart';

/// Escolha de voz do usuário.
///
/// - [AutomaticVoice]: o app escolhe a melhor voz em português (política do
///   `VoiceSelector`, que prefere vozes que funcionam offline). É o padrão.
/// - [DeviceDefaultVoice]: a voz padrão do aparelho.
/// - [SpecificVoice]: uma voz escolhida na lista.
sealed class VoiceChoice {
  const VoiceChoice();
}

final class AutomaticVoice extends VoiceChoice {
  const AutomaticVoice();

  @override
  bool operator ==(Object other) => other is AutomaticVoice;

  @override
  int get hashCode => (AutomaticVoice).hashCode;

  @override
  String toString() => 'AutomaticVoice';
}

final class DeviceDefaultVoice extends VoiceChoice {
  const DeviceDefaultVoice();

  @override
  bool operator ==(Object other) => other is DeviceDefaultVoice;

  @override
  int get hashCode => (DeviceDefaultVoice).hashCode;

  @override
  String toString() => 'DeviceDefaultVoice';
}

final class SpecificVoice extends VoiceChoice {
  const SpecificVoice(this.voice);

  final Voice voice;

  @override
  bool operator ==(Object other) =>
      other is SpecificVoice && other.voice == voice;

  @override
  int get hashCode => voice.hashCode;

  @override
  String toString() => 'SpecificVoice($voice)';
}
