import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/domain/rosary/prayers.dart';
import 'package:terco_virtual/domain/speech/pronunciation.dart';

void main() {
  group('Pronunciation.forSpeech', () {
    test('troca "perdoamos" por "perdoâmos"', () {
      expect(
        Pronunciation.forSpeech('assim como nós perdoamos a quem'),
        'assim como nós perdoâmos a quem',
      );
    });

    test('preserva a inicial maiúscula', () {
      expect(Pronunciation.forSpeech('Perdoamos'), 'Perdoâmos');
    });

    test('troca todas as ocorrências', () {
      expect(
        Pronunciation.forSpeech('perdoamos e perdoamos'),
        'perdoâmos e perdoâmos',
      );
    });

    test('não mexe em palavras parecidas', () {
      expect(Pronunciation.forSpeech('perdoai-nos'), 'perdoai-nos');
      expect(Pronunciation.forSpeech('perdoamoss'), 'perdoamoss');
      expect(Pronunciation.forSpeech('superdoamos'), 'superdoamos');
    });

    test('texto sem palavras da tabela fica igual', () {
      expect(Pronunciation.forSpeech(Prayers.aveMaria), Prayers.aveMaria);
      expect(Pronunciation.forSpeech(''), '');
    });

    test('troca "contemplamos" por "contemplâmos"', () {
      expect(
        Pronunciation.forSpeech('Neste primeiro mistério, contemplamos: a'),
        'Neste primeiro mistério, contemplâmos: a',
      );
      expect(Pronunciation.forSpeech('Contemplamos'), 'Contemplâmos');
      expect(Pronunciation.forSpeech('contemplando'), 'contemplando');
    });

    test('só o Pai-Nosso muda entre as orações', () {
      expect(
        Pronunciation.forSpeech(Prayers.paiNosso),
        isNot(Prayers.paiNosso),
      );
      expect(
        Pronunciation.forSpeech(Prayers.paiNosso),
        Prayers.paiNosso.replaceAll('perdoamos', 'perdoâmos'),
      );
      for (final prayer in [
        Prayers.creio,
        Prayers.aveMaria,
        Prayers.gloria,
        Prayers.salveRainha,
        Prayers.omeuJesus,
      ]) {
        expect(Pronunciation.forSpeech(prayer), prayer);
      }
    });

    test('as trocas mantêm o tamanho do texto (o destaque depende disso)', () {
      for (final entry in Pronunciation.replacements.entries) {
        expect(entry.value.length, entry.key.length, reason: entry.key);
      }
    });

    test('a tabela guarda a forma original em minúsculas', () {
      expect(Pronunciation.replacements['perdoamos'], 'perdoâmos');
    });
  });
}
