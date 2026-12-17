import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/game_decks.dart';
import '../content_view_model.dart';
import 'game_session.dart';

/// Carta del juego de memoria.
@immutable
class MemoryCard {
  const MemoryCard(this.species, {this.up = false, this.matched = false});
  final NatureCard species;
  final bool up;
  final bool matched;

  MemoryCard flip({bool? up, bool? matched}) =>
      MemoryCard(species, up: up ?? this.up, matched: matched ?? this.matched);
}

/// Estado de "Guardianes de la Naturaleza".
@immutable
class MemoryState {
  const MemoryState({
    this.started = false,
    this.cards = const [],
    this.open = const [],
    this.locked = false,
    this.moves = 0,
    this.seconds = 0,
    this.lastFound,
    this.result,
  });

  final bool started;
  final List<MemoryCard> cards;

  /// Cartas boca arriba que aún no forman pareja.
  final List<int> open;

  /// Mientras se ven dos cartas distintas no se puede tocar otra.
  final bool locked;
  final int moves;
  final int seconds;
  final NatureCard? lastFound;
  final GameResult? result;

  int get found => cards.where((c) => c.matched).length ~/ 2;
  bool get done => cards.isNotEmpty && cards.every((c) => c.matched);

  MemoryState copyWith({
    List<MemoryCard>? cards,
    List<int>? open,
    bool? locked,
    int? moves,
    int? seconds,
    NatureCard? lastFound,
    GameResult? result,
  }) => MemoryState(
    started: started,
    cards: cards ?? this.cards,
    open: open ?? this.open,
    locked: locked ?? this.locked,
    moves: moves ?? this.moves,
    seconds: seconds ?? this.seconds,
    lastFound: lastFound ?? this.lastFound,
    result: result ?? this.result,
  );
}

class MemoryViewModel extends Notifier<MemoryState> {
  static const pairs = 6;
  static const mismatchDelay = Duration(milliseconds: 850);
  static const resultDelay = Duration(milliseconds: 600);

  Timer? _clock;
  Timer? _pending;

  @override
  MemoryState build() {
    ref.onDispose(_stopTimers);
    return const MemoryState();
  }

  void _stopTimers() {
    _clock?.cancel();
    _pending?.cancel();
  }

  void start() {
    _stopTimers();
    final rand = ref.read(gameRandomProvider);
    final chosen = ([
      ...ref.read(catalogProvider).decks.nature,
    ]..shuffle(rand)).take(pairs);
    state = MemoryState(
      started: true,
      cards: [
        for (final s in chosen) ...[MemoryCard(s), MemoryCard(s)],
      ]..shuffle(rand),
    );
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      state = state.copyWith(seconds: state.seconds + 1);
    });
  }

  /// Da vuelta la carta [i]. Devuelve `null` si no se pudo, `true` si formó
  /// pareja, `false` en cualquier otro caso.
  bool? flip(int i) {
    final card = state.cards[i];
    if (state.locked || card.up || card.matched || state.done) return null;
    final cards = [...state.cards]..[i] = card.flip(up: true);
    final open = [...state.open, i];
    if (open.length < 2) {
      state = state.copyWith(cards: cards, open: open);
      return false;
    }

    final moves = state.moves + 1;
    final (a, b) = (open[0], open[1]);
    if (cards[a].species == cards[b].species) {
      cards[a] = cards[a].flip(matched: true);
      cards[b] = cards[b].flip(matched: true);
      state = state.copyWith(
        cards: cards,
        open: const [],
        moves: moves,
        lastFound: cards[a].species,
      );
      if (state.done) _win();
      return true;
    }
    state = state.copyWith(
      cards: cards,
      open: open,
      moves: moves,
      locked: true,
    );
    _pending = Timer(mismatchDelay, () {
      final back = [...state.cards];
      back[a] = back[a].flip(up: false);
      back[b] = back[b].flip(up: false);
      state = state.copyWith(cards: back, open: const [], locked: false);
    });
    return false;
  }

  void _win() {
    _clock?.cancel();
    final moves = state.moves, seconds = state.seconds;
    _pending = Timer(resultDelay, () {
      state = state.copyWith(
        result: GameResult(
          won: true,
          score: math.max(0, 100 - moves * 3),
          // 6 parejas: el mínimo posible son 6 intentos.
          stars: moves <= 10
              ? 3
              : moves <= 16
              ? 2
              : 1,
          summary:
              'Encontraste las $pairs parejas en $moves intentos y $seconds segundos.',
        ),
      );
    });
  }
}

final memoryProvider =
    NotifierProvider.autoDispose<MemoryViewModel, MemoryState>(
      MemoryViewModel.new,
    );
