/// Uma voz de síntese disponível no aparelho.
///
/// A identidade da voz é o par [name] + [locale]; os demais campos descrevem
/// como ela pode ser usada.
class Voice {
  const Voice({
    required this.name,
    required this.locale,
    this.requiresNetwork = false,
    this.isInstalled = true,
  });

  final String name;

  /// Idioma da voz, ex.: `pt-BR` ou `pt_BR`.
  final String locale;

  /// A voz só funciona com internet.
  final bool requiresNetwork;

  /// A voz está instalada no aparelho (vozes não instaladas não podem falar).
  final bool isInstalled;

  String get _normalizedLocale => locale.toLowerCase().replaceAll('_', '-');

  bool get isBrazilianPortuguese => _normalizedLocale == 'pt-br';

  bool get isPortuguese =>
      _normalizedLocale == 'pt' || _normalizedLocale.startsWith('pt-');

  /// Instalada e sem depender de internet.
  bool get isUsableOffline => isInstalled && !requiresNetwork;

  @override
  bool operator ==(Object other) =>
      other is Voice && other.name == name && other.locale == locale;

  @override
  int get hashCode => Object.hash(name, locale);

  @override
  String toString() => 'Voice($name, $locale)';
}
