import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/domain/speech/speaker_state.dart';

import '../../support/fake_speaker.dart';

/// Garante que o FakeSpeaker respeita o contrato do Speaker, para os testes
/// das próximas tarefas poderem confiar nele.
void main() {
  test('uma nova fala interrompe a anterior (sem fila)', () async {
    final speaker = FakeSpeaker();

    await speaker.speak('primeira');
    await speaker.speak('segunda');

    expect(speaker.current, 'segunda');
    expect(speaker.spoken, ['primeira', 'segunda']);
    expect(speaker.state, SpeakerState.speaking);
  });

  test('stop volta para idle e limpa a fala atual', () async {
    final speaker = FakeSpeaker();
    await speaker.speak('oi');

    await speaker.stop();

    expect(speaker.current, isNull);
    expect(speaker.state, SpeakerState.idle);
    expect(speaker.stopCount, 1);
  });

  test('texto vazio é ignorado', () async {
    final speaker = FakeSpeaker();

    await speaker.speak('   ');

    expect(speaker.spoken, isEmpty);
    expect(speaker.state, SpeakerState.idle);
  });

  test('falha vira unavailable e nunca lança', () async {
    final speaker = FakeSpeaker()..failOnSpeak = true;

    await speaker.speak('oi');
    await speaker.stop();
    await speaker.speak('de novo');

    expect(speaker.state, SpeakerState.unavailable);
    expect(speaker.spoken, isEmpty);
  });

  test('finishSpeaking volta para idle e emite os estados', () async {
    final speaker = FakeSpeaker();
    final states = <SpeakerState>[];
    speaker.stateChanges.listen(states.add);

    await speaker.speak('oi');
    speaker.finishSpeaking();
    await Future<void>.delayed(Duration.zero);

    expect(states, [SpeakerState.speaking, SpeakerState.idle]);
    await speaker.dispose();
  });

  group('conclusão natural', () {
    test('finishSpeaking emite a conclusão, depois do idle', () async {
      final speaker = FakeSpeaker();
      final log = <String>[];
      speaker.stateChanges.listen((s) => log.add(s.name));
      speaker.completions.listen((_) => log.add('CONCLUIU'));

      await speaker.speak('oi');
      speaker.finishSpeaking();
      await Future<void>.delayed(Duration.zero);

      expect(log, ['speaking', 'idle', 'CONCLUIU']);
      await speaker.dispose();
    });

    test('stop e interrupção por nova fala não emitem a conclusão', () async {
      final speaker = FakeSpeaker();
      var completions = 0;
      speaker.completions.listen((_) => completions++);

      await speaker.speak('primeira');
      await speaker.speak('segunda');
      await speaker.stop();
      await Future<void>.delayed(Duration.zero);

      expect(completions, 0);
      await speaker.dispose();
    });

    test(
      'uma nova fala sobre outra passa por idle antes de speaking',
      () async {
        final speaker = FakeSpeaker();
        final states = <SpeakerState>[];
        speaker.stateChanges.listen(states.add);

        await speaker.speak('primeira');
        await speaker.speak('segunda');
        await Future<void>.delayed(Duration.zero);

        expect(states, [
          SpeakerState.speaking,
          SpeakerState.idle,
          SpeakerState.speaking,
        ]);
        await speaker.dispose();
      },
    );
  });

  test('velocidade é saneada', () async {
    final speaker = FakeSpeaker();

    await speaker.setRate(9);

    expect(speaker.rate, 1.0);
  });
}
