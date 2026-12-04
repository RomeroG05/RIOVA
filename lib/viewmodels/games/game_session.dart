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
  });

  final bool won;
  final int score;
  final String summary;
}
