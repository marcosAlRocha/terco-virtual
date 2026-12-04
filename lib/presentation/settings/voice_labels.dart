import 'package:terco_virtual/domain/speech/voice.dart';

/// Uma voz com rótulos legíveis para a tela de configurações.
class VoiceOption {
  const VoiceOption({
    required this.voice,
    required this.title,
    required this.subtitle,
  });

  final Voice voice;

  /// Ex.: "Português (Brasil) · Voz 2".
  final String title;

  /// Nome técnico da voz e se ela funciona offline.
  final String subtitle;
}

/// Nome legível do idioma de uma voz.
String languageName(String locale) {
  final normalized = locale.toLowerCase().replaceAll('_', '-');
  return switch (normalized) {
    'pt-br' => 'Português (Brasil)',
    'pt-pt' => 'Português (Portugal)',
    'pt' => 'Português',
    _ => locale.replaceAll('_', '-'),
  };
}

/// Rotula as vozes na ordem recebida, numerando as do mesmo idioma
/// ("Voz 1", "Voz 2"...), já que os nomes técnicos não dizem nada ao usuário.
List<VoiceOption> describeVoices(List<Voice> voices) {
  final counters = <String, int>{};
  return [
    for (final voice in voices)
      () {
        final language = languageName(voice.locale);
        final number = counters.update(
          language,
          (value) => value + 1,
          ifAbsent: () => 1,
        );
        final access = voice.requiresNetwork
            ? 'Precisa de internet'
            : 'Funciona offline';
        return VoiceOption(
          voice: voice,
          title: '$language · Voz $number',
          subtitle: '$access · ${voice.name}',
        );
      }(),
  ];
}

/// Rótulo curto de uma voz já escolhida (ex.: na opção "Automática").
String shortVoiceLabel(Voice voice, List<Voice> among) {
  final sameLanguage = among
      .where((v) => languageName(v.locale) == languageName(voice.locale))
      .toList();
  final index = sameLanguage.indexOf(voice);
  final number = index < 0 ? 1 : index + 1;
  return '${languageName(voice.locale)} · Voz $number';
}
