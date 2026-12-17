import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/game_decks.dart';
import '../content_view_model.dart';
import 'game_session.dart';

enum DetectivePhase { intro, playing, over }

/// Estado del "Detective de Inundaciones".
@immutable
class DetectiveState {
  const DetectiveState({
    this.phase = DetectivePhase.intro,
    this.clues = const [],
    this.paused = false,
    this.seconds = DetectiveViewModel.totalSeconds,
    this.lives = DetectiveViewModel.lives,
    this.lupas = DetectiveViewModel.lupas,
    this.mistakes = 0,
    this.current = 0,
    this.solved = const {},
    this.eliminated = const {},
    this.wrongOption,
    this.answered = false,
    this.wrongTool,
    this.result,
  });

  final DetectivePhase phase;
  final List<DetectiveClue> clues;
  final bool paused;
  final int seconds;
  final int lives;

  /// Super Lupas que quedan (cada una descarta una respuesta incorrecta).
  final int lupas;
  final int mistakes;

  /// Pista abierta.
  final int current;
  final Set<int> solved;

  /// Opciones descartadas de la pista abierta.
  final Set<int> eliminated;
  final int? wrongOption;

  /// Si ya se respondió bien la pregunta (falta elegir la herramienta).
  final bool answered;
  final ClueTool? wrongTool;
  final GameResult? result;

  bool get playing => phase == DetectivePhase.playing;
  DetectiveClue get clue => clues[current];
  double get resolved => clues.isEmpty ? 0 : solved.length / clues.length;

  /// Altura del agua en la escena: baja al resolver, sube con los errores.
  double get waterLevel =>
      (0.7 - resolved * 0.7 + mistakes * 0.08).clamp(0.0, 1.0);

  DetectiveState copyWith({
    DetectivePhase? phase,
    bool? paused,
    int? seconds,
    int? lives,
    int? lupas,
    int? mistakes,
    int? current,
    Set<int>? solved,
    Set<int>? eliminated,
    int? Function()? wrongOption,
    bool? answered,
    ClueTool? Function()? wrongTool,
    GameResult? result,
  }) => DetectiveState(
    phase: phase ?? this.phase,
    clues: clues,
    paused: paused ?? this.paused,
    seconds: seconds ?? this.seconds,
    lives: lives ?? this.lives,
    lupas: lupas ?? this.lupas,
    mistakes: mistakes ?? this.mistakes,
    current: current ?? this.current,
    solved: solved ?? this.solved,
    eliminated: eliminated ?? this.eliminated,
    wrongOption: wrongOption == null ? this.wrongOption : wrongOption(),
    answered: answered ?? this.answered,
    wrongTool: wrongTool == null ? this.wrongTool : wrongTool(),
    result: result ?? this.result,
  );

  /// Abre la pista [i] con la pregunta sin responder.
  DetectiveState openClue(int i) => copyWith(
    current: i,
    eliminated: const {},
    wrongOption: () => null,
    wrongTool: () => null,
    answered: false,
  );
}

class DetectiveViewModel extends Notifier<DetectiveState> {
  static const totalSeconds = 180;
  static const lives = 3;
  static const lupas = 2;

  /// Pausas para ver la animación antes de seguir.
  static const loseDelay = Duration(milliseconds: 450);
  static const winDelay = Duration(milliseconds: 500);
  static const nextClueDelay = Duration(milliseconds: 650);

  Timer? _clock;
  Timer? _pending;

  @override
  DetectiveState build() {
    ref.onDispose(_stopTimers);
    return const DetectiveState();
  }

  void _stopTimers() {
    _clock?.cancel();
    _pending?.cancel();
  }

  void start() {
    _stopTimers();
    final clues = ref.read(catalogProvider).decks.clues;
    if (clues.isEmpty) return;
    state = DetectiveState(phase: DetectivePhase.playing, clues: clues);
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.paused || !state.playing) return;
      state = state.copyWith(seconds: state.seconds - 1);
      if (state.seconds <= 0) _end(false);
    });
  }

  void setPaused(bool paused) {
    if (state.playing) state = state.copyWith(paused: paused);
  }

  void togglePause() => setPaused(!state.paused);

  /// Abre la pista [i] si aún no está resuelta. Devuelve si se abrió.
  bool selectSpot(int i) {
    if (!state.playing || state.solved.contains(i)) return false;
    state = state.openClue(i);
    return true;
  }

  DetectiveState _withMistake(DetectiveState s) {
    final next = s.copyWith(lives: s.lives - 1, mistakes: s.mistakes + 1);
    if (next.lives <= 0) {
      _pending?.cancel();
      _pending = Timer(loseDelay, () => _end(false));
    }
    return next;
  }

  /// Responde la pregunta de la pista abierta. Devuelve si acertó (o `null`
  /// si no aplica).
  bool? answer(int i) {
    final s = state;
    if (!s.playing || s.answered || s.eliminated.contains(i)) return null;
    if (i == s.clue.answer) {
      state = s.copyWith(answered: true, wrongOption: () => null);
      return true;
    }
    state = _withMistake(
      s.copyWith(wrongOption: () => i, eliminated: {...s.eliminated, i}),
    );
    return false;
  }

  /// Usa una Super Lupa. Devuelve si se pudo.
  bool useLupa() {
    final s = state;
    if (!s.playing || s.lupas == 0 || s.answered) return false;
    final candidates = [
      for (var i = 0; i < s.clue.options.length; i++)
        if (i != s.clue.answer && !s.eliminated.contains(i)) i,
    ];
    if (candidates.isEmpty) return false;
    state = s.copyWith(
      lupas: s.lupas - 1,
      eliminated: {...s.eliminated, candidates.first},
    );
    return true;
  }

  /// Elige la herramienta de mitigación. Devuelve si era la correcta (o
  /// `null` si no aplica).
  bool? pickTool(ClueTool tool) {
    final s = state;
    if (!s.answered || !s.playing || s.solved.contains(s.current)) return null;
    if (tool != s.clue.tool) {
      state = _withMistake(s.copyWith(wrongTool: () => tool));
      return false;
    }
    final solved = {...s.solved, s.current};
    state = s.copyWith(solved: solved);
    _pending?.cancel();
    if (solved.length == s.clues.length) {
      _pending = Timer(winDelay, () => _end(true));
    } else {
      _pending = Timer(nextClueDelay, () {
        final next = List.generate(
          s.clues.length,
          (i) => i,
        ).firstWhere((i) => !state.solved.contains(i));
        state = state.openClue(next);
      });
    }
    return true;
  }

  void _end(bool won) {
    if (!state.playing) return;
    _stopTimers();
    final s = state;
    final lives = s.lives, seconds = s.seconds;
    state = s.copyWith(
      phase: DetectivePhase.over,
      result: GameResult(
        won: won,
        score: s.solved.length * 100 + lives * 50 + seconds,
        // Una estrella por vida que conserva.
        stars: won ? lives.clamp(1, 3) : 0,
        summary: won
            ? 'Resolviste el Caso Malacatos con $lives ${lives == 1 ? 'vida' : 'vidas'} y ${seconds}s de sobra.'
            : 'Encontraste ${s.solved.length} de ${s.clues.length} causas. ¡Los detectives nunca se rinden!',
      ),
    );
  }
}

final detectiveProvider =
    NotifierProvider.autoDispose<DetectiveViewModel, DetectiveState>(
      DetectiveViewModel.new,
    );
