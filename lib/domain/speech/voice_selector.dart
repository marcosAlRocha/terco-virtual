import 'package:terco_virtual/domain/logging/logger.dart';
import 'package:terco_virtual/domain/speech/speaker.dart';
import 'package:terco_virtual/domain/speech/voice.dart';

/// Política de escolha de voz. O app funciona offline e só usa vozes locais:
/// as que exigem internet nunca são escolhidas. Ordem de preferência:
///
/// 1. pt-BR local
/// 2. qualquer português local
/// 3. a voz padrão do aparelho (`null`)
///
/// Vozes não instaladas ou que exigem internet nunca são escolhidas.
class VoiceSelector {
  const VoiceSelector(this._logger);

  final Logger _logger;

  /// Devolve a melhor voz local, ou `null` para usar a voz padrão do aparelho.
  /// Cada fallback é registrado em log.
  Voice? select(List<Voice> voices) {
    final usable = voices.where((v) => v.isUsableOffline).toList();

    final localBr = _first(usable, (v) => v.isBrazilianPortuguese);
    if (localBr != null) {
      _logger.info('Voz selecionada: $localBr');
      return localBr;
    }

    final localPt = _first(usable, (v) => v.isPortuguese);
    if (localPt != null) {
      _logger.warn(
        'Sem voz pt-BR local; usando voz local em português: $localPt',
      );
      return localPt;
    }

    _logger.warn('Sem voz local em português; usando a voz padrão do aparelho');
    return null;
  }

  /// Escolhe a melhor voz entre as do [speaker] e a aplica.
  Future<Voice?> applyBest(Speaker speaker) async {
    final voice = select(await speaker.availableVoices());
    await speaker.setVoice(voice);
    return voice;
  }

  Voice? _first(List<Voice> voices, bool Function(Voice) test) {
    for (final voice in voices) {
      if (test(voice)) return voice;
    }
    return null;
  }
}
