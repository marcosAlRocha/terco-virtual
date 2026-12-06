import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:terco_virtual/domain/logging/logger.dart';
import 'package:terco_virtual/domain/rosary/mystery_of_the_day.dart';
import 'package:terco_virtual/domain/rosary/mystery_set.dart';
import 'package:terco_virtual/domain/rosary/rosary_builder.dart';
import 'package:terco_virtual/domain/rosary/rosary_progress.dart';
import 'package:terco_virtual/domain/rosary/rosary_step.dart';
import 'package:terco_virtual/domain/settings/playback_preferences.dart';
import 'package:terco_virtual/domain/speech/speaker.dart';
import 'package:terco_virtual/domain/speech/pronunciation.dart';
import 'package:terco_virtual/domain/speech/speaker_state.dart';
import 'package:terco_virtual/domain/speech/speech_range.dart';

/// Controla a reza do terço: progresso, conjunto de mistérios e leitura em voz
/// alta. Não depende de widgets, então é testável com um `FakeSpeaker`.
///
/// A leitura começa **desligada**: o app abre em silêncio e só fala depois que
/// o usuário aperta "iniciar leitura". Com a leitura ligada, cada passo novo
/// (avançar ou voltar) é falado, interrompendo a fala anterior.
///
/// No modo automático (ver [PlaybackPreferences]), quando a fala de um passo
/// **termina sozinha**, o controle espera a pausa configurada e avança para o
/// próximo, até o fim do terço. A voz é preparada por quem cuida das
/// configurações (`SettingsController`), não por este controle.
class RosaryController extends ChangeNotifier {
  RosaryController({
    required this._speaker,
    required this._preferences,
    required MysteryOfTheDay mysteryOfTheDay,
    required this._logger,
    this._builder = const RosaryBuilder(),
    this.speakingDebounce = const Duration(milliseconds: 200),
  }) {
    suggestedMysterySet = mysteryOfTheDay.today();
    _mysterySet = suggestedMysterySet;
    _progress = RosaryProgress(_builder.build(_mysterySet));
  }

  final Speaker _speaker;
  final PlaybackPreferences _preferences;
  final Logger _logger;
  final RosaryBuilder _builder;

  /// Tempo que o indicador de "falando" espera antes de apagar. Evita piscar
  /// no `idle` rápido que o motor emite ao interromper uma fala por outra.
  final Duration speakingDebounce;

  /// Conjunto de mistérios do dia, sugerido na abertura do app.
  late final MysterySet suggestedMysterySet;

  late MysterySet _mysterySet;
  late RosaryProgress _progress;
  bool _reading = false;
  bool _speaking = false;
  bool _voiceUnavailable = false;
  bool _disposed = false;
  Timer? _idleTimer;
  Timer? _advanceTimer;
  int? _speakingIndex;
  // Verdadeiro entre pedir uma fala e o motor avisar que ela começou: um término
  // que chega nesse intervalo é da fala anterior e não pode valer para a atual.
  bool _awaitingStart = false;
  StreamSubscription<SpeakerState>? _subscription;
  StreamSubscription<void>? _completionSubscription;
  StreamSubscription<SpeechRange>? _progressSubscription;
  SpeechRange? _spokenRange;

  MysterySet get mysterySet => _mysterySet;

  RosaryProgress get progress => _progress;

  RosaryStep get current => _progress.current;

  /// Leitura em voz alta ligada.
  bool get isReading => _reading;

  /// O motor está falando (com atraso para não piscar).
  bool get isSpeaking => _speaking;

  /// Trecho do texto do passo atual que a voz está lendo agora; nulo quando não
  /// há fala em andamento ou o motor não informa o progresso.
  SpeechRange? get spokenRange => _spokenRange;

  /// Sem motor de voz: o terço segue em modo só texto.
  bool get voiceUnavailable => _voiceUnavailable;

  bool get canGoBack => !_progress.isFirst;

  bool get canGoNext => !_progress.isLast;

  /// Conta física do passo atual (0 a 58); nulo na cruz.
  int? get currentBead => current.beadIndex;

  /// Seção do terço e, nas Ave-Marias, o contador: "2ª dezena · 3/10".
  String get positionLabel {
    final steps = _progress.steps;
    final index = _progress.index;
    final step = steps[index];
    final decade = step.decade;
    final firstDecade = steps.indexWhere((s) => s.decade != null);

    bool sameSection(int i) {
      final other = steps[i];
      if (decade != null) return other.decade == decade;
      return other.decade == null && (i < firstDecade) == (index < firstDecade);
    }

    final section = decade != null
        ? '$decadeª dezena'
        : (index < firstDecade ? 'Orações iniciais' : 'Orações finais');

    if (step.kind != StepKind.aveMaria) return section;

    var total = 0;
    var number = 0;
    for (var i = 0; i < steps.length; i++) {
      if (steps[i].kind == StepKind.aveMaria && sameSection(i)) {
        total++;
        if (i <= index) number++;
      }
    }
    return '$section · $number/$total';
  }

  /// Começa a acompanhar o motor de voz. Chamar depois de a voz estar
  /// preparada (`SettingsController.start`).
  Future<void> start() async {
    _subscription ??= _speaker.stateChanges.listen(_onSpeakerState);
    _completionSubscription ??= _speaker.completions.listen(
      (_) => _onSpeechCompleted(),
    );
    _progressSubscription ??= _speaker.progress.listen(_onSpeechProgress);
    _setVoiceUnavailable(_speaker.state == SpeakerState.unavailable);
    _logger.info('Terço pronto: mistérios ${_mysterySet.label}');
  }

  void next() {
    _cancelAdvance();
    _clearSpokenRange();
    final moved = _progress.next();
    if (identical(moved, _progress)) return;
    _progress = moved;
    notifyListeners();
    _readCurrent();
  }

  void previous() {
    _cancelAdvance();
    _clearSpokenRange();
    final moved = _progress.previous();
    if (identical(moved, _progress)) return;
    _progress = moved;
    notifyListeners();
    _readCurrent();
  }

  /// Volta ao primeiro passo, em silêncio.
  void restart() {
    _logger.info('Terço reiniciado');
    _cancelAdvance();
    _spokenRange = null;
    _progress = RosaryProgress(_builder.build(_mysterySet));
    _reading = false;
    notifyListeners();
    unawaited(_speaker.stop());
  }

  /// Liga a leitura (falando o passo atual) ou a pausa (parando a fala).
  void toggleReading() {
    _reading = !_reading;
    _cancelAdvance();
    _spokenRange = null;
    notifyListeners();
    if (_reading) {
      _readCurrent();
    } else {
      unawaited(_speaker.stop());
    }
  }

  /// Pausa a leitura se estiver ligada (ex.: ao abrir as configurações, onde a
  /// amostra de voz não pode ser confundida com o fim da fala de um passo).
  void pauseReading() {
    if (_reading) toggleReading();
  }

  /// Troca o conjunto de mistérios e reinicia o terço, em silêncio.
  void selectMystery(MysterySet set) {
    if (set == _mysterySet) return;
    _logger.info('Mistérios trocados: ${_mysterySet.label} -> ${set.label}');
    _cancelAdvance();
    _spokenRange = null;
    _mysterySet = set;
    _progress = RosaryProgress(_builder.build(set));
    _reading = false;
    notifyListeners();
    unawaited(_speaker.stop());
  }

  void _readCurrent() {
    if (!_reading) return;
    _speakingIndex = _progress.index;
    _awaitingStart = true;
    _spokenRange = null;
    unawaited(_speaker.speak(Pronunciation.forSpeech(current.text)));
  }

  /// Apaga o destaque sem avisar a tela; quem chama já notifica em seguida.
  void _clearSpokenRange() => _spokenRange = null;

  /// A voz informou o trecho que está lendo. Ignorado fora da leitura ou
  /// enquanto a fala pedida ainda não começou (o aviso é da fala anterior).
  void _onSpeechProgress(SpeechRange range) {
    if (_disposed || !_reading || _awaitingStart) return;
    if (_speakingIndex != _progress.index) return;
    final clamped = range.clampedTo(current.text.length);
    if (clamped == null || clamped == _spokenRange) return;
    _spokenRange = clamped;
    notifyListeners();
  }

  void _cancelAdvance() {
    _advanceTimer?.cancel();
    _advanceTimer = null;
  }

  /// A fala de um passo terminou sozinha. No modo automático, avança depois da
  /// pausa; no último passo, para a leitura. Só vale para o passo que estava
  /// sendo falado: se o usuário já mudou de passo, o evento é ignorado.
  void _onSpeechCompleted() {
    if (_disposed || !_reading || _speakingIndex != _progress.index) return;
    if (_awaitingStart || !_preferences.autoAdvance) return;

    if (_progress.isLast) {
      _logger.info('Terço concluído');
      _reading = false;
      notifyListeners();
      return;
    }

    final index = _progress.index;
    _cancelAdvance();
    _advanceTimer = Timer(_preferences.pauseBetweenPrayers, () {
      if (_disposed || !_reading || !_preferences.autoAdvance) return;
      if (_progress.index != index) return;
      next();
    });
  }

  void _onSpeakerState(SpeakerState state) {
    switch (state) {
      case SpeakerState.speaking:
        _awaitingStart = false;
        _idleTimer?.cancel();
        _setSpeaking(true);
      case SpeakerState.idle:
        _idleTimer?.cancel();
        _idleTimer = Timer(speakingDebounce, () {
          _clearSpokenRangeAndNotify();
          _setSpeaking(false);
        });
      case SpeakerState.unavailable:
        _idleTimer?.cancel();
        if (_disposed) return;
        _speaking = false;
        _spokenRange = null;
        _voiceUnavailable = true;
        notifyListeners();
    }
  }

  void _clearSpokenRangeAndNotify() {
    if (_disposed || _spokenRange == null) return;
    _spokenRange = null;
    notifyListeners();
  }

  void _setSpeaking(bool value) {
    if (_disposed || _speaking == value) return;
    _speaking = value;
    notifyListeners();
  }

  void _setVoiceUnavailable(bool value) {
    if (_disposed || _voiceUnavailable == value) return;
    _voiceUnavailable = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _idleTimer?.cancel();
    _cancelAdvance();
    unawaited(_subscription?.cancel());
    unawaited(_completionSubscription?.cancel());
    unawaited(_progressSubscription?.cancel());
    super.dispose();
  }
}
