import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/place.dart';
import '../content_view_model.dart';
import 'game_session.dart';

/// Tablero del rompecabezas deslizante. `cells[pos]` = pieza que ocupa esa
/// posición; la pieza `n*n-1` es el hueco. Lógica pura, testeable.
class SlidePuzzle {
  SlidePuzzle._(this.n, this.cells);

  final int n;
  final List<int> cells;

  int get blank => n * n - 1;
  int get blankPos => cells.indexOf(blank);
  bool get isSolved {
    for (var i = 0; i < cells.length; i++) {
      if (cells[i] != i) return false;
    }
    return true;
  }

  /// Mezcla con movimientos válidos desde el estado resuelto: siempre tiene
  /// solución (una permutación al azar podría no tenerla).
  factory SlidePuzzle.shuffled(int n, math.Random rnd, {int moves = 150}) {
    final p = SlidePuzzle._(n, List.generate(n * n, (i) => i));
    var last = -1;
    for (var k = 0; k < moves || p.isSolved; k++) {
      final options = p.movable().where((pos) => pos != last).toList();
      final pick = options[rnd.nextInt(options.length)];
      last = p.blankPos;
      p.move(pick);
    }
    return p;
  }

  SlidePuzzle copy() => SlidePuzzle._(n, [...cells]);

  /// Posiciones vecinas del hueco (las piezas que se pueden mover).
  List<int> movable() {
    final b = blankPos, r = b ~/ n, c = b % n;
    return [
      if (r > 0) b - n,
      if (r < n - 1) b + n,
      if (c > 0) b - 1,
      if (c < n - 1) b + 1,
    ];
  }

  /// Mueve la pieza de [pos] al hueco si es vecina. Devuelve si se movió.
  bool move(int pos) {
    if (!movable().contains(pos)) return false;
    final b = blankPos;
    cells[b] = cells[pos];
    cells[pos] = blank;
    return true;
  }

  int positionOf(int tile) => cells.indexOf(tile);
}

/// Estado de "Rompecabezas del Río".
@immutable
class PuzzleState {
  const PuzzleState({
    this.puzzle,
    this.place,
    this.photo,
    this.moves = 0,
    this.seconds = 0,
    this.solved = false,
    this.result,
  });

  final SlidePuzzle? puzzle;
  final Place? place;
  final PlacePhoto? photo;
  final int moves;
  final int seconds;
  final bool solved;
  final GameResult? result;

  bool get started => puzzle != null;

  PuzzleState copyWith({
    SlidePuzzle? puzzle,
    int? moves,
    int? seconds,
    bool? solved,
    GameResult? result,
  }) => PuzzleState(
    puzzle: puzzle ?? this.puzzle,
    place: place,
    photo: photo,
    moves: moves ?? this.moves,
    seconds: seconds ?? this.seconds,
    solved: solved ?? this.solved,
    result: result ?? this.result,
  );
}

class PuzzleViewModel extends Notifier<PuzzleState> {
  static const size = 3;

  /// Pausa para admirar la foto armada antes del resultado.
  static const celebrate = Duration(milliseconds: 1600);

  Timer? _clock;
  Timer? _reveal;

  @override
  PuzzleState build() {
    ref.onDispose(_stopTimers);
    return const PuzzleState();
  }

  void _stopTimers() {
    _clock?.cancel();
    _reveal?.cancel();
  }

  void start() {
    final rand = ref.read(gameRandomProvider);
    final options = [
      for (final p in ref.read(catalogProvider).places)
        for (final ph in p.photos)
          if (!ph.drawing) (p, ph),
    ];
    if (options.isEmpty) return;
    final (place, photo) = options[rand.nextInt(options.length)];
    _stopTimers();
    state = PuzzleState(
      puzzle: SlidePuzzle.shuffled(size, rand),
      place: place,
      photo: photo,
    );
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!state.solved) state = state.copyWith(seconds: state.seconds + 1);
    });
  }

  /// Desliza la pieza de [pos]. Devuelve si se movió.
  bool tap(int pos) {
    final puzzle = state.puzzle;
    if (puzzle == null || state.solved) return false;
    final next = puzzle.copy();
    if (!next.move(pos)) return false;
    final moves = state.moves + 1;
    state = state.copyWith(puzzle: next, moves: moves, solved: next.isSolved);
    if (next.isSolved) {
      _clock?.cancel();
      _reveal = Timer(celebrate, () {
        final place = state.place!;
        state = state.copyWith(
          result: GameResult(
            won: true,
            score: math.max(10, 400 - moves * 2 - state.seconds),
            stars: moves <= 60
                ? 3
                : moves <= 120
                ? 2
                : 1,
            summary:
                'Armaste la foto de ${place.shortName} en $moves movimientos. ${place.fact}',
          ),
        );
      });
    }
    return true;
  }
}

final puzzleProvider =
    NotifierProvider.autoDispose<PuzzleViewModel, PuzzleState>(
      PuzzleViewModel.new,
    );
