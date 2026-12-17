import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'game_session.dart';

// Conexiones de cada pieza como máscara de bits.
/// Bits de conexión: norte, este, sur y oeste.
abstract final class Pipe {
  static const n = 1, e = 2, s = 4, w = 8;
}

const _n = Pipe.n, _e = Pipe.e, _s = Pipe.s, _w = Pipe.w;

int rotateMask(int m, int turns) {
  var r = m;
  for (var i = 0; i < turns % 4; i++) {
    r = ((r << 1) | (r >> 3)) & 15;
  }
  return r;
}

/// Tablero del rompecabezas. Lógica pura, sin Flutter: fácil de testear.
class PipeBoard {
  PipeBoard._(this.size, this.base, this.turns);

  final int size;

  /// Forma de cada pieza sin rotar.
  final List<int> base;

  /// Cuartos de vuelta aplicados (acumulativos, para animar siempre en
  /// sentido horario).
  final List<int> turns;

  int mask(int i) => rotateMask(base[i], turns[i]);

  /// Genera un tablero con solución garantizada: primero traza un camino
  /// aleatorio de la esquina superior izquierda a la inferior derecha,
  /// asigna las piezas que ese camino necesita, rellena el resto y por
  /// último gira todo al azar.
  factory PipeBoard.generate(int size, math.Random rnd) {
    final total = size * size;
    final path = <int>[];
    final seen = <int>{};

    bool dfs(int cell) {
      path.add(cell);
      seen.add(cell);
      if (cell == total - 1) return true;
      final r = cell ~/ size, c = cell % size;
      final next = <int>[
        if (r > 0) cell - size,
        if (c < size - 1) cell + 1,
        if (r < size - 1) cell + size,
        if (c > 0) cell - 1,
      ]..shuffle(rnd);
      for (final nx in next) {
        if (!seen.contains(nx) && dfs(nx)) return true;
      }
      path.removeLast();
      return false;
    }

    dfs(0);

    final solved = List<int>.filled(total, 0);
    for (var i = 0; i < path.length; i++) {
      final cell = path[i];
      var m = 0;
      if (i == 0) m |= _n; // entra desde el nacimiento
      if (i == path.length - 1) m |= _s; // sale hacia el río
      for (final other in [
        if (i > 0) path[i - 1],
        if (i < path.length - 1) path[i + 1],
      ]) {
        final d = other - cell;
        if (d == -size) m |= _n;
        if (d == size) m |= _s;
        if (d == 1) m |= _e;
        if (d == -1) m |= _w;
      }
      solved[cell] = m;
    }
    const fillers = [_n | _s, _n | _e, _n | _e | _s];
    for (var i = 0; i < total; i++) {
      if (solved[i] == 0) {
        solved[i] = rotateMask(
          fillers[rnd.nextInt(fillers.length)],
          rnd.nextInt(4),
        );
      }
    }

    final turns = List<int>.generate(total, (_) => rnd.nextInt(4));
    final board = PipeBoard._(size, solved, turns);
    if (board.isSolved) {
      board.turns[0] += 1;
    }
    return board;
  }

  void rotate(int i) => turns[i]++;

  /// Copia con la pieza [i] girada un cuarto de vuelta.
  PipeBoard rotated(int i) => PipeBoard._(size, base, [...turns])..rotate(i);

  /// Celdas con agua (recorrido desde el nacimiento) y su distancia.
  Map<int, int> flow() {
    final result = <int, int>{};
    if (mask(0) & _n == 0) return result;
    final queue = <int>[0];
    result[0] = 0;
    while (queue.isNotEmpty) {
      final cell = queue.removeAt(0);
      final m = mask(cell);
      final r = cell ~/ size, c = cell % size;
      void tryGo(int bit, int opposite, bool ok, int nx) {
        if (!ok || m & bit == 0 || result.containsKey(nx)) return;
        if (mask(nx) & opposite == 0) return;
        result[nx] = result[cell]! + 1;
        queue.add(nx);
      }

      tryGo(_n, _s, r > 0, cell - size);
      tryGo(_s, _n, r < size - 1, cell + size);
      tryGo(_e, _w, c < size - 1, cell + 1);
      tryGo(_w, _e, c > 0, cell - 1);
    }
    return result;
  }

  bool get isSolved {
    final f = flow();
    final last = size * size - 1;
    return f.containsKey(last) && mask(last) & _s != 0;
  }
}

/// Estado de "El Camino del Agua".
@immutable
class WaterPathState {
  const WaterPathState({
    this.board,
    this.level = 0,
    this.moves = 0,
    this.stars = 0,
    this.levelDone = false,
    this.result,
  });

  final PipeBoard? board;
  final int level;
  final int moves;
  final int stars;
  final bool levelDone;
  final GameResult? result;

  bool get started => board != null;
  bool get lastLevel => level >= WaterPathViewModel.sizes.length - 1;
}

class WaterPathViewModel extends Notifier<WaterPathState> {
  static const sizes = [4, 5, 5];

  @override
  WaterPathState build() => const WaterPathState();

  PipeBoard _board(int level) =>
      PipeBoard.generate(sizes[level], ref.read(gameRandomProvider));

  void start() => state = WaterPathState(board: _board(0));

  /// Tablero nuevo para el mismo nivel.
  void reshuffle() {
    if (!state.started || state.levelDone) return;
    state = WaterPathState(
      board: _board(state.level),
      level: state.level,
      stars: state.stars,
    );
  }

  /// Gira la pieza [i]. Devuelve `null` si no se pudo, `true` si con eso el
  /// agua llegó al río, `false` si no.
  bool? rotate(int i) {
    final board = state.board;
    if (board == null || state.levelDone) return null;
    final next = board.rotated(i);
    final moves = state.moves + 1;
    final solved = next.isSolved;
    var stars = state.stars;
    if (solved) {
      final n = next.size * next.size;
      stars += moves <= n
          ? 3
          : moves <= n * 1.6
          ? 2
          : 1;
    }
    state = WaterPathState(
      board: next,
      level: state.level,
      moves: moves,
      stars: stars,
      levelDone: solved,
    );
    return solved;
  }

  /// Pasa al siguiente nivel o, si era el último, termina la partida.
  void next() {
    if (!state.levelDone || state.result != null) return;
    if (!state.lastLevel) {
      final level = state.level + 1;
      state = WaterPathState(
        board: _board(level),
        level: level,
        stars: state.stars,
      );
      return;
    }
    final stars = state.stars;
    state = WaterPathState(
      board: state.board,
      level: state.level,
      moves: state.moves,
      stars: stars,
      levelDone: true,
      result: GameResult(
        won: true,
        score: stars,
        // 3 niveles × 3 estrellas = 9 posibles.
        stars: stars >= 8
            ? 3
            : stars >= 6
            ? 2
            : 1,
        summary:
            'Llevaste el agua limpia hasta el río Zamora en los ${sizes.length} niveles. Estrellas: $stars de ${sizes.length * 3}.',
      ),
    );
  }
}

final waterPathProvider =
    NotifierProvider.autoDispose<WaterPathViewModel, WaterPathState>(
      WaterPathViewModel.new,
    );
