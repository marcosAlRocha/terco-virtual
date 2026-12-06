import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/domain/speech/speech_range.dart';

void main() {
  group('SpeechRange', () {
    test('mantém trecho dentro do texto', () {
      expect(const SpeechRange(2, 5).clampedTo(10), const SpeechRange(2, 5));
    });

    test('corta o que passa do fim do texto', () {
      expect(const SpeechRange(8, 20).clampedTo(10), const SpeechRange(8, 10));
    });

    test('trecho todo além do fim ou vazio não tem destaque', () {
      expect(const SpeechRange(12, 15).clampedTo(10), isNull);
      expect(const SpeechRange(3, 3).clampedTo(10), isNull);
    });

    test('igualdade por valor', () {
      expect(const SpeechRange(1, 2), const SpeechRange(1, 2));
      expect(const SpeechRange(1, 2), isNot(const SpeechRange(1, 3)));
    });
  });
}
