import 'package:terco_virtual/domain/logging/logger.dart';
import 'package:terco_virtual/domain/speech/speaker.dart';
import 'package:terco_virtual/domain/speech/voice.dart';

/// Política de escolha de voz. O app funciona offline, então vozes locais têm
/// prioridade sobre as que exigem internet. Ordem de preferência:
///
/// 1. pt-BR local
/// 2. qualquer português local
/// 3. pt-BR que exige internet
/// 4. qualquer português que exige internet
/// 5. a voz padrão do aparelho (`null`)
///
/// Vozes não instaladas nunca são escolhidas.
class VoiceSelector {
  const VoiceSelector(this._logger);

  final Logger _logger;

  /// Devolve a melhor voz, ou `null` para usar a voz padrão do aparelho.
  /// Cada fallback é registrado em log.
  Voice? select(List<Voice> voices) {
    final installed = voices.where((v) => v.isInstalled).toList();

    final localBr = _first(
      installed,
      (v) => v.isUsableOffline && v.isBrazilianPortuguese,
    );
    if (localBr != null) {
      _logger.info('Voz selecionada: $localBr');
      return localBr;
    }

    final localPt = _first(
      installed,
      (v) => v.isUsableOffline && v.isPortuguese,
    );
    if (localPt != null) {
      _logger.warn(
        'Sem voz pt-BR local; usando voz local em português: $localPt',
      );
      return localPt;
    }

    final networkBr = _first(installed, (v) => v.isBrazilianPortuguese);
    if (networkBr != null) {
      _logger.warn(
        'Sem voz local em português; usando voz que exige internet: $networkBr',
      );
      return networkBr;
    }

    final networkPt = _first(installed, (v) => v.isPortuguese);
    if (networkPt != null) {
      _logger.warn(
        'Sem voz local em português; usando voz que exige internet: $networkPt',
      );
      return networkPt;
    }

    _logger.warn('Sem voz em português; usando a voz padrão do aparelho');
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
