/// Ajustes de pronúncia aplicados **só ao texto falado**.
///
/// Os motores de voz às vezes leem mal certas palavras. Em vez de mudar a grafia
/// da oração (que aparece na tela e foi validada), troca-se a palavra por uma
/// forma que o motor pronuncia melhor, apenas na hora de falar.
abstract final class Pronunciation {
  /// Palavra como aparece na oração -> forma enviada ao motor de voz.
  static const Map<String, String> replacements = {
    // "nós perdoamos": o motor tende a abrir a vogal; o acento fecha o "a".
    'perdoamos': 'perdoâmos',
    // "nós contemplamos": mesmo caso, o acento fecha o "a".
    'contemplamos': 'contemplâmos',
  };

  static final List<(RegExp, String)> _rules = [
    for (final entry in replacements.entries)
      (
        // Palavra inteira, sem confundir com trechos de outras palavras.
        RegExp(
          '(?<![\\p{L}])${RegExp.escape(entry.key)}(?![\\p{L}])',
          caseSensitive: false,
          unicode: true,
        ),
        entry.value,
      ),
  ];

  /// O texto como deve ser enviado ao motor de voz.
  static String forSpeech(String text) {
    var result = text;
    for (final (pattern, replacement) in _rules) {
      result = result.replaceAllMapped(pattern, (match) {
        final original = match.group(0)!;
        final startsUpper =
            original.isNotEmpty && original[0] != original[0].toLowerCase();
        return startsUpper
            ? replacement[0].toUpperCase() + replacement.substring(1)
            : replacement;
      });
    }
    return result;
  }
}
