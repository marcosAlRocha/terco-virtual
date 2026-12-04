import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:terco_virtual/domain/logging/logger.dart';
import 'package:terco_virtual/domain/rosary/mystery_of_the_day.dart';
import 'package:terco_virtual/domain/rosary/mystery_set.dart';
import 'package:terco_virtual/domain/rosary/rosary_builder.dart';
import 'package:terco_virtual/domain/rosary/rosary_progress.dart';
import 'package:terco_virtual/domain/rosary/rosary_step.dart';
import 'package:terco_virtual/domain/speech/speaker.dart';
import 'package:terco_virtual/domain/speech/speaker_state.dart';
import 'package:terco_virtual/domain/speech/voice_selector.dart';

/// Controla a reza do terço: progresso, conjunto de mistérios e leitura em voz
/// alta. Não depende de widgets, então é testável com um `FakeSpeaker`.
///
/// A leitura começa **desligada**: o app abre em silêncio e só fala depois que
/// o usuário aperta "iniciar leitura". Com a leitura ligada, cada passo novo
/// (avançar ou voltar) é falado, interrompendo a fala anterior.
class RosaryController extends ChangeNotifier {
  RosaryController({
    required this._speaker,
    required this._voiceSelector,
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
  final VoiceSelector _voiceSelector;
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
  StreamSubscription<SpeakerState>? _subscription;

  MysterySet get mysterySet => _mysterySet;

  RosaryProgress get progress => _progress;

  RosaryStep get current => _progress.current;

  /// Leitura em voz alta ligada.
  bool get isReading => _reading;

  /// O motor está falando (com atraso para não piscar).
  bool get isSpeaking => _speaking;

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

  /// Prepara o motor de voz. Pode ser chamado em segundo plano na abertura.
  Future<void> start() async {
    _subscription ??= _speaker.stateChanges.listen(_onSpeakerState);
    await _speaker.initialize();
    if (_speaker.state != SpeakerState.unavailable) {
      await _voiceSelector.applyBest(_speaker);
    }
    _setVoiceUnavailable(_speaker.state == SpeakerState.unavailable);
    _logger.info('Terço pronto: mistérios ${_mysterySet.label}');
  }

  void next() {
    final moved = _progress.next();
    if (identical(moved, _progress)) return;
    _progress = moved;
    notifyListeners();
    _readCurrent();
  }

  void previous() {
    final moved = _progress.previous();
    if (identical(moved, _progress)) return;
    _progress = moved;
    notifyListeners();
    _readCurrent();
  }

  /// Volta ao primeiro passo, em silêncio.
  void restart() {
    _logger.info('Terço reiniciado');
    _progress = RosaryProgress(_builder.build(_mysterySet));
    _reading = false;
    notifyListeners();
    unawaited(_speaker.stop());
  }

  /// Liga a leitura (falando o passo atual) ou a pausa (parando a fala).
  void toggleReading() {
    _reading = !_reading;
    notifyListeners();
    if (_reading) {
      _readCurrent();
    } else {
      unawaited(_speaker.stop());
    }
  }

  /// Troca o conjunto de mistérios e reinicia o terço, em silêncio.
  void selectMystery(MysterySet set) {
    if (set == _mysterySet) return;
    _logger.info('Mistérios trocados: ${_mysterySet.label} -> ${set.label}');
    _mysterySet = set;
    _progress = RosaryProgress(_builder.build(set));
    _reading = false;
    notifyListeners();
    unawaited(_speaker.stop());
  }

  void _readCurrent() {
    if (!_reading) return;
    unawaited(_speaker.speak(current.text));
  }

  void _onSpeakerState(SpeakerState state) {
    switch (state) {
      case SpeakerState.speaking:
        _idleTimer?.cancel();
        _setSpeaking(true);
      case SpeakerState.idle:
        _idleTimer?.cancel();
        _idleTimer = Timer(speakingDebounce, () => _setSpeaking(false));
      case SpeakerState.unavailable:
        _idleTimer?.cancel();
        if (_disposed) return;
        _speaking = false;
        _voiceUnavailable = true;
        notifyListeners();
    }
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
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
