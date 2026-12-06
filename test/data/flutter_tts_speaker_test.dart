import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:terco_virtual/data/speech/flutter_tts_speaker.dart';
import 'package:terco_virtual/domain/logging/logger.dart';
import 'package:terco_virtual/domain/speech/speaker_state.dart';
import 'package:terco_virtual/domain/speech/speech_range.dart';
import 'package:terco_virtual/domain/speech/voice.dart';

class _RecordingLogger implements Logger {
  final warns = <String>[];
  final errors = <String>[];

  @override
  void info(String message) {}

  @override
  void warn(String message, {Object? error, StackTrace? stackTrace}) =>
      warns.add(message);

  @override
  void error(String message, {Object? error, StackTrace? stackTrace}) =>
      errors.add(message);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('flutter_tts');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late List<MethodCall> calls;
  late Object? Function(MethodCall call) onCall;
  late _RecordingLogger logger;
  late FlutterTtsSpeaker speaker;

  Object? defaultAnswer(MethodCall call) => switch (call.method) {
    'getVoices' => [
      {'name': 'pt-br-x-abc', 'locale': 'pt-BR'},
      {
        'name': 'pt-br-x-net',
        'locale': 'pt-BR',
        'network_required': '1',
        'features': 'notInstalled	embeddedTts',
      },
      {'name': 'en-us-x', 'locale': 'en-US', 'network_required': '0'},
      {'name': 'sem-locale'},
      'lixo',
    ],
    _ => 1,
  };

  /// Simula um evento vindo do lado nativo (ex.: `speak.onStart`).
  Future<void> nativeEvent(String method, [Object? arguments]) async {
    await messenger.handlePlatformMessage(
      'flutter_tts',
      const StandardMethodCodec().encodeMethodCall(
        MethodCall(method, arguments),
      ),
      (_) {},
    );
  }

  setUp(() {
    calls = [];
    onCall = defaultAnswer;
    logger = _RecordingLogger();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return onCall(call);
    });
    speaker = FlutterTtsSpeaker(tts: FlutterTts(), logger: logger);
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(channel, null);
    await speaker.dispose();
  });

  List<String> methods() => calls.map((c) => c.method).toList();

  /// No Android o plugin envia um mapa com `text`; em outras plataformas,
  /// o próprio texto.
  String textOf(MethodCall call) {
    final args = call.arguments;
    return args is Map ? args['text'] as String : args as String;
  }

  group('progresso', () {
    test('repassa o trecho lido informado pelo motor', () async {
      await speaker.initialize();
      final ranges = <SpeechRange>[];
      final sub = speaker.progress.listen(ranges.add);

      await nativeEvent('speak.onProgress', {
        'text': 'Ave Maria',
        'start': '4',
        'end': '9',
        'word': 'Maria',
      });
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(ranges, [const SpeechRange(4, 9)]);
    });

    test('ignora posições inválidas', () async {
      await speaker.initialize();
      final ranges = <SpeechRange>[];
      final sub = speaker.progress.listen(ranges.add);

      await nativeEvent('speak.onProgress', {
        'text': 'x',
        'start': '-1',
        'end': '3',
        'word': '',
      });
      await nativeEvent('speak.onProgress', {
        'text': 'x',
        'start': '5',
        'end': '5',
        'word': '',
      });
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(ranges, isEmpty);
    });
  });

  group('initialize', () {
    test('com vozes disponíveis fica idle', () async {
      await speaker.initialize();

      expect(speaker.state, SpeakerState.idle);
      expect(logger.errors, isEmpty);
    });

    test('sem nenhuma voz vira unavailable e registra', () async {
      onCall = (call) => call.method == 'getVoices' ? <Object?>[] : 1;

      await speaker.initialize();

      expect(speaker.state, SpeakerState.unavailable);
      expect(logger.errors.single, contains('Nenhuma voz'));
    });

    test('exceção do plugin vira unavailable sem lançar', () async {
      onCall = (call) => throw PlatformException(code: 'sem-tts');

      await speaker.initialize();

      expect(speaker.state, SpeakerState.unavailable);
      expect(logger.errors, isNotEmpty);
    });

    test('pode se recuperar chamando initialize de novo', () async {
      onCall = (call) => throw PlatformException(code: 'sem-tts');
      await speaker.initialize();
      expect(speaker.state, SpeakerState.unavailable);

      onCall = defaultAnswer;
      await speaker.initialize();

      expect(speaker.state, SpeakerState.idle);
    });

    test('nunca ativa awaitSpeakCompletion (evita descartar falas)', () async {
      await speaker.initialize();
      await speaker.speak('oi');

      expect(methods(), isNot(contains('awaitSpeakCompletion')));
    });
  });

  group('vozes', () {
    test('lista só as vozes válidas', () async {
      final voices = await speaker.availableVoices();

      expect(voices.map((v) => v.name), [
        'pt-br-x-abc',
        'pt-br-x-net',
        'en-us-x',
      ]);
      expect(voices[0].isUsableOffline, isTrue);
      expect(voices[1].requiresNetwork, isTrue);
      expect(voices[1].isInstalled, isFalse);
      expect(voices[2].isUsableOffline, isTrue);
    });

    test('resposta que não é lista vira lista vazia', () async {
      onCall = (call) => 'nada';

      expect(await speaker.availableVoices(), isEmpty);
    });

    test('falha ao listar vira unavailable', () async {
      onCall = (call) => throw PlatformException(code: 'x');

      expect(await speaker.availableVoices(), isEmpty);
      expect(speaker.state, SpeakerState.unavailable);
    });

    test('setVoice envia nome e idioma ao plugin', () async {
      await speaker.setVoice(const Voice(name: 'pt-br-x-abc', locale: 'pt-BR'));

      final call = calls.singleWhere((c) => c.method == 'setVoice');
      expect(call.arguments, {'name': 'pt-br-x-abc', 'locale': 'pt-BR'});
    });

    test('setVoice(null) volta para a voz padrão', () async {
      await speaker.setVoice(null);

      expect(methods(), ['clearVoice']);
    });

    test('voz removida: registra e volta para a padrão', () async {
      onCall = (call) =>
          call.method == 'setVoice' ? throw PlatformException(code: 'x') : 1;

      await speaker.setVoice(const Voice(name: 'sumiu', locale: 'pt-BR'));

      expect(logger.warns.single, contains('voltando à voz padrão'));
      expect(methods(), ['setVoice', 'clearVoice']);
      expect(speaker.state, SpeakerState.idle);
    });

    test('se nem a voz padrão funciona, vira unavailable', () async {
      onCall = (call) => throw PlatformException(code: 'x');

      await speaker.setVoice(const Voice(name: 'sumiu', locale: 'pt-BR'));

      expect(speaker.state, SpeakerState.unavailable);
    });

    test('indisponível: setVoice não chama o plugin', () async {
      onCall = (call) => throw PlatformException(code: 'x');
      await speaker.initialize();
      calls.clear();

      await speaker.setVoice(null);

      expect(calls, isEmpty);
    });
  });

  group('velocidade', () {
    test('envia a velocidade ao plugin', () async {
      await speaker.setRate(0.4);

      expect(calls.single.method, 'setSpeechRate');
      expect(calls.single.arguments, 0.4);
    });

    test('valor fora da faixa é limitado e registrado', () async {
      await speaker.setRate(3);

      expect(calls.single.arguments, 1.0);
      expect(logger.warns.single, contains('fora da faixa'));
    });

    test(
      'falha ao definir velocidade não derruba nem torna indisponível',
      () async {
        onCall = (call) => throw PlatformException(code: 'x');

        await speaker.setRate(0.5);

        expect(speaker.state, SpeakerState.idle);
        expect(logger.warns, isNotEmpty);
      },
    );

    test('indisponível: não chama o plugin', () async {
      onCall = (call) => throw PlatformException(code: 'x');
      await speaker.initialize();
      calls.clear();

      await speaker.setRate(0.5);

      expect(calls, isEmpty);
    });
  });

  group('falar', () {
    test('envia o texto ao plugin', () async {
      await speaker.speak('Ave Maria');

      final call = calls.singleWhere((c) => c.method == 'speak');
      expect(textOf(call), 'Ave Maria');
    });

    test(
      'duas falas seguidas enviam as duas (a nova substitui a anterior)',
      () async {
        await speaker.speak('primeira');
        await speaker.speak('segunda');

        final texts = calls
            .where((c) => c.method == 'speak')
            .map(textOf)
            .toList();
        expect(texts, ['primeira', 'segunda']);
      },
    );

    test('texto vazio é ignorado', () async {
      await speaker.speak('  ');

      expect(calls, isEmpty);
    });

    test('acompanha início e fim da fala pelos eventos nativos', () async {
      await speaker.initialize();
      final states = <SpeakerState>[];
      speaker.stateChanges.listen(states.add);

      await nativeEvent('speak.onStart');
      await nativeEvent('speak.onComplete');
      await nativeEvent('speak.onStart');
      await nativeEvent('speak.onCancel');
      await Future<void>.delayed(Duration.zero);

      expect(states, [
        SpeakerState.speaking,
        SpeakerState.idle,
        SpeakerState.speaking,
        SpeakerState.idle,
      ]);
    });

    test('erro nativo é registrado e volta para idle', () async {
      await speaker.initialize();
      await nativeEvent('speak.onStart');

      await nativeEvent('speak.onError', 'motor quebrou');

      expect(speaker.state, SpeakerState.idle);
      expect(logger.errors.single, contains('motor quebrou'));
    });

    test('resultado 0 do plugin é registrado sem derrubar', () async {
      onCall = (call) => call.method == 'speak' ? 0 : 1;

      await speaker.speak('oi');

      expect(speaker.state, SpeakerState.idle);
      expect(logger.warns.single, contains('recusou'));
    });

    test(
      'falha ao falar vira unavailable (modo só texto) sem lançar',
      () async {
        onCall = (call) => call.method == 'speak'
            ? throw PlatformException(code: 'sem-tts')
            : 1;

        await speaker.speak('oi');

        expect(speaker.state, SpeakerState.unavailable);
        expect(logger.errors, isNotEmpty);
      },
    );

    test('depois de indisponível, não fala mais e avisa', () async {
      onCall = (call) => throw PlatformException(code: 'x');
      await speaker.speak('oi');
      calls.clear();

      await speaker.speak('de novo');

      expect(calls, isEmpty);
      expect(logger.warns.single, contains('indisponível'));
    });

    test('eventos nativos não tiram o estado de indisponível', () async {
      onCall = (call) => throw PlatformException(code: 'x');
      await speaker.initialize();

      await nativeEvent('speak.onComplete');
      await nativeEvent('speak.onStart');

      expect(speaker.state, SpeakerState.unavailable);
    });
  });

  group('conclusão natural da fala', () {
    Future<List<String>> record() async {
      await speaker.initialize();
      final log = <String>[];
      speaker.stateChanges.listen((s) => log.add('estado:${s.name}'));
      speaker.completions.listen((_) => log.add('CONCLUIU'));
      return log;
    }

    test('o término natural emite a conclusão', () async {
      final log = await record();

      await nativeEvent('speak.onStart');
      await nativeEvent('speak.onComplete');
      await Future<void>.delayed(Duration.zero);

      expect(log, ['estado:speaking', 'estado:idle', 'CONCLUIU']);
    });

    test('o cancelamento nativo não emite a conclusão', () async {
      final log = await record();

      await nativeEvent('speak.onStart');
      await nativeEvent('speak.onCancel');
      await Future<void>.delayed(Duration.zero);

      expect(log, ['estado:speaking', 'estado:idle']);
    });

    test('stop() não emite a conclusão', () async {
      final log = await record();
      await nativeEvent('speak.onStart');

      await speaker.stop();
      await Future<void>.delayed(Duration.zero);

      expect(log, isNot(contains('CONCLUIU')));
    });

    test('estados e conclusões chegam na ordem em que aconteceram', () async {
      final log = await record();

      // Uma fala é cortada por outra e a segunda termina sozinha.
      await nativeEvent('speak.onStart');
      await nativeEvent('speak.onCancel');
      await nativeEvent('speak.onStart');
      await nativeEvent('speak.onComplete');
      await Future<void>.delayed(Duration.zero);

      expect(log, [
        'estado:speaking',
        'estado:idle',
        'estado:speaking',
        'estado:idle',
        'CONCLUIU',
      ]);
    });

    test('indisponível: eventos nativos não emitem a conclusão', () async {
      onCall = (call) => throw PlatformException(code: 'x');
      final log = await record();

      await nativeEvent('speak.onComplete');
      await Future<void>.delayed(Duration.zero);

      expect(log, isNot(contains('CONCLUIU')));
    });
  });

  group('parar', () {
    test('stop chama o plugin e volta para idle', () async {
      await speaker.initialize();
      await nativeEvent('speak.onStart');

      await speaker.stop();

      expect(methods(), contains('stop'));
      expect(speaker.state, SpeakerState.idle);
    });

    test('falha ao parar é registrada sem lançar', () async {
      onCall = (call) =>
          call.method == 'stop' ? throw PlatformException(code: 'x') : 1;

      await speaker.stop();

      expect(logger.warns.single, contains('interromper'));
    });

    test('indisponível: stop não chama o plugin', () async {
      onCall = (call) => throw PlatformException(code: 'x');
      await speaker.initialize();
      calls.clear();

      await speaker.stop();

      expect(calls, isEmpty);
    });
  });
}
