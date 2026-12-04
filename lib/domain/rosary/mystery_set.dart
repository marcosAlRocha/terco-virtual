/// Os quatro conjuntos de mistérios do terço, com os títulos da Canção Nova.
enum MysterySet {
  gozosos(
    label: 'Gozosos',
    singular: 'gozoso',
    mysteries: [
      'A Anunciação de São Gabriel à Virgem Maria',
      'A visitação de Nossa Senhora à sua prima Santa Isabel',
      'O nascimento do Menino Jesus em Belém',
      'A Apresentação do Senhor ao Templo (e a purificação da Virgem Maria)',
      'A perda e o encontro do Menino Jesus no Templo',
    ],
  ),
  luminosos(
    label: 'Luminosos',
    singular: 'luminoso',
    mysteries: [
      'O batismo de Jesus no Rio Jordão',
      'A autorrevelação de Jesus nas bodas de Caná',
      'O anúncio do Reino de Deus e o convite à conversão',
      'A Transfiguração de Jesus',
      'A instituição da Eucaristia',
    ],
  ),
  dolorosos(
    label: 'Dolorosos',
    singular: 'doloroso',
    mysteries: [
      'A agonia de Jesus no Horto das Oliveiras',
      'A flagelação de Jesus',
      'A coroação de espinhos',
      'Jesus carregando a cruz até o Calvário',
      'A crucificação e morte de Jesus',
    ],
  ),
  gloriosos(
    label: 'Gloriosos',
    singular: 'glorioso',
    mysteries: [
      'A Ressurreição de Jesus',
      'A Ascensão de Jesus aos céus',
      'A vinda do Espírito Santo sobre os Apóstolos reunidos com Maria no cenáculo',
      'A Assunção de Nossa Senhora ao céu',
      'A coroação de Nossa Senhora no céu',
    ],
  );

  const MysterySet({
    required this.label,
    required this.singular,
    required this.mysteries,
  });

  /// Nome exibido (plural), ex.: "Gozosos".
  final String label;

  /// Forma singular usada no anúncio do mistério, ex.: "gozoso".
  final String singular;

  /// Títulos dos cinco mistérios, em ordem.
  final List<String> mysteries;
}
