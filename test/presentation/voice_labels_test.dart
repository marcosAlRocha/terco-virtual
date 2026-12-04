import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/domain/speech/voice.dart';
import 'package:terco_virtual/presentation/settings/voice_labels.dart';

void main() {
  group('languageName', () {
    test('traduz os idiomas em português', () {
      expect(languageName('pt-BR'), 'Português (Brasil)');
      expect(languageName('pt_BR'), 'Português (Brasil)');
      expect(languageName('pt-PT'), 'Português (Portugal)');
      expect(languageName('pt'), 'Português');
    });

    test('outros idiomas mostram o código', () {
      expect(languageName('en-US'), 'en-US');
      expect(languageName('es_ES'), 'es-ES');
    });
  });

  group('describeVoices', () {
    const a = Voice(name: 'pt-br-local-1', locale: 'pt-BR');
    const b = Voice(name: 'pt-br-net', locale: 'pt-BR', requiresNetwork: true);
    const c = Voice(name: 'pt-pt-local', locale: 'pt-PT');

    test('numera as vozes de cada idioma separadamente', () {
      final options = describeVoices([a, b, c]);

      expect(options.map((o) => o.title), [
        'Português (Brasil) · Voz 1',
        'Português (Brasil) · Voz 2',
        'Português (Portugal) · Voz 1',
      ]);
    });

    test('o subtítulo diz se funciona offline e mostra o nome técnico', () {
      final options = describeVoices([a, b]);

      expect(options[0].subtitle, 'Funciona offline · pt-br-local-1');
      expect(options[1].subtitle, 'Precisa de internet · pt-br-net');
      expect(options[0].voice, a);
    });

    test('lista vazia devolve lista vazia', () {
      expect(describeVoices(const []), isEmpty);
    });
  });

  group('shortVoiceLabel', () {
    const a = Voice(name: 'a', locale: 'pt-BR');
    const b = Voice(name: 'b', locale: 'pt-BR');

    test('usa a posição da voz entre as do mesmo idioma', () {
      expect(shortVoiceLabel(b, [a, b]), 'Português (Brasil) · Voz 2');
      expect(shortVoiceLabel(a, [a, b]), 'Português (Brasil) · Voz 1');
    });

    test('voz fora da lista cai em "Voz 1"', () {
      expect(shortVoiceLabel(a, const []), 'Português (Brasil) · Voz 1');
    });
  });
}
