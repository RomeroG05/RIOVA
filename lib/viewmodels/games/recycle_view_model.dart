import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/game_decks.dart';
import '../content_view_model.dart';
import 'game_session.dart';

/// Último residuo soltado en un tacho.
@immutable
class RecycleDrop {
  const RecycleDrop(this.waste, this.bin, {required this.right});
  final Waste waste;
  final WasteBin bin;
  final bool right;
}

/// Estado de "Recicla en la Orilla".
@immutable
class RecycleState {
  const RecycleState({
    this.started = false,
    this.over = false,
    this.paused = false,
    this.queue = const [],
    this.sorted = 0,
    this.lives = RecycleViewModel.lives,
    this.left = RecycleViewModel.seconds,
    this.mistakes = 0,
    this.goodDrops = 0,
    this.lastGoodBin,
    this.lastDrop,
    this.result,
  });

  final bool started;
  final bool over;
  final bool paused;
  final List<Waste> queue;
  final int sorted;
  final int lives;
  final int left;
  final int mistakes;

  /// Aciertos (sirve para animar el tacho que recibió el residuo).
  final int goodDrops;
  final WasteBin? lastGoodBin;
  final RecycleDrop? lastDrop;
  final GameResult? result;

  Waste? get current => queue.isEmpty ? null : queue.first;

  RecycleState copyWith({
    bool? over,
    bool? paused,
    List<Waste>? queue,
    int? sorted,
    int? lives,
    int? left,
    int? mistakes,
    int? goodDrops,
    WasteBin? lastGoodBin,
    RecycleDrop? lastDrop,
    GameResult? result,
  }) => RecycleState(
    started: started,
    over: over ?? this.over,
    paused: paused ?? this.paused,
    queue: queue ?? this.queue,
    sorted: sorted ?? this.sorted,
    lives: lives ?? this.lives,
    left: left ?? this.left,
    mistakes: mistakes ?? this.mistakes,
    goodDrops: goodDrops ?? this.goodDrops,
    lastGoodBin: lastGoodBin ?? this.lastGoodBin,
    lastDrop: lastDrop ?? this.lastDrop,
    result: result ?? this.result,
  );
}

class RecycleViewModel extends Notifier<RecycleState> {
  static const total = 12;
  static const seconds = 75;
  static const lives = 3;
  static const resultDelay = Duration(milliseconds: 500);

  Timer? _clock;
  Timer? _reveal;

  @override
  RecycleState build() {
    ref.onDispose(_stopTimers);
    return const RecycleState();
  }

  void _stopTimers() {
    _clock?.cancel();
    _reveal?.cancel();
  }

  void start() {
    _stopTimers();
    final pool = [...ref.read(catalogProvider).decks.wastes]
      ..shuffle(ref.read(gameRandomProvider));
    state = RecycleState(started: true, queue: pool.take(total).toList());
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.paused || state.over) return;
      state = state.copyWith(left: state.left - 1);
      if (state.left <= 0) _end(false);
    });
  }

  void setPaused(bool paused) {
    if (!state.over) state = state.copyWith(paused: paused);
  }

  void togglePause() => setPaused(!state.paused);

  /// Suelta [w] en [bin]. Devuelve si acertó (o `null` si no aplica).
  bool? drop(Waste w, WasteBin bin) {
    if (state.over || state.queue.isEmpty) return null;
    if (w.bin == bin) {
      state = state.copyWith(
        queue: state.queue.sublist(1),
        sorted: state.sorted + 1,
        goodDrops: state.goodDrops + 1,
        lastGoodBin: bin,
        lastDrop: RecycleDrop(w, bin, right: true),
      );
      if (state.queue.isEmpty) _end(true);
      return true;
    }
    state = state.copyWith(
      lives: state.lives - 1,
      mistakes: state.mistakes + 1,
      lastDrop: RecycleDrop(w, bin, right: false),
    );
    if (state.lives <= 0) _end(false);
    return false;
  }

  void _end(bool won) {
    if (state.over) return;
    _clock?.cancel();
    state = state.copyWith(over: true);
    final sorted = state.sorted;
    final score = sorted * 10 + state.left;
    _reveal = Timer(resultDelay, () {
      state = state.copyWith(
        result: GameResult(
          won: won,
          score: score,
          // Con 3 vidas, quien gana se equivocó como mucho 2 veces.
          stars: !won
              ? 0
              : state.mistakes == 0
              ? 3
              : state.mistakes == 1
              ? 2
              : 1,
          summary: won
              ? '¡Clasificaste los $total residuos! La orilla quedó limpia y el río te lo agradece.'
              : 'Clasificaste $sorted de $total residuos. ¡Recuerda: separar la basura evita que llegue al río!',
        ),
      );
    });
  }
}

final recycleProvider =
    NotifierProvider.autoDispose<RecycleViewModel, RecycleState>(
      RecycleViewModel.new,
    );
