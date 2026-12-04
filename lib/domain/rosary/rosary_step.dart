/// Tipo de cada passo da reza do terço.
enum StepKind {
  oracaoPreparatoria,
  oferecimento,
  sinalDaCruz,
  creio,
  paiNosso,
  aveMaria,
  gloria,
  omeuJesus,
  anuncioDoMisterio,
  agradecimento,
  salveRainha,
}

/// Um passo da reza: uma oração (ou anúncio de mistério) a ser dita.
///
/// [beadIndex] é a conta física (0 a 58) associada ao passo. É nulo quando o
/// passo ocorre na cruz ou antes da primeira conta. Passos sem conta própria
/// (Glória, Ó meu Jesus, agradecimento etc.) herdam a conta anterior; o
/// anúncio do mistério usa a conta do Pai-Nosso que o segue.
///
/// [decade] (1 a 5) indica a dezena; é nulo fora das dezenas.
class RosaryStep {
  const RosaryStep({
    required this.kind,
    required this.title,
    required this.text,
    this.beadIndex,
    this.decade,
  });

  final StepKind kind;
  final String title;
  final String text;
  final int? beadIndex;
  final int? decade;
}
