import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Azar de los minijuegos. Las pruebas lo reemplazan por un `Random(seed)`
/// para que cada partida sea reproducible.
final gameRandomProvider = Provider<math.Random>((ref) => math.Random());

/// Resultado de una partida terminada: la vista lo muestra y lo registra con
/// `ExplorerViewModel.completeGame`.
@immutable
class GameResult {
  const GameResult({
    required this.won,
    required this.score,
    required this.summary,
    this.stars = 0,
  });

  final bool won;

  /// Puntaje propio de cada juego (escalas distintas: no comparar entre
  /// juegos). Para eso están las [stars].
  final int score;
  final String summary;

  /// Estrellas de la partida (1–3 si ganó, 0 si no). Cada juego las decide
  /// según su dificultad: vidas, errores, tiempo o movimientos.
  final int stars;
}
