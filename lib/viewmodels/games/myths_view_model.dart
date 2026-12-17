import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/game_decks.dart';
import '../content_view_model.dart';
import 'game_session.dart';

/// Estado de "Mitos y Verdades".
@immutable
class MythsState {
  const MythsState({
    this.started = false,
    this.deck = const [],
    this.index = 0,
    this.correct = 0,
    this.mistakes = 0,
    this.last,
    this.result,
  });

  final bool started;
  final List<MythCard> deck;
  final int index;
  final int correct;
  final int mistakes;

  /// Última tarjeta respondida y si el explorador acertó.
  final (MythCard, bool)? last;
  final GameResult? result;

  bool get done => index >= deck.length;
  MythCard? get current => done ? null : deck[index];
  MythCard? get next => index + 1 < deck.length ? deck[index + 1] : null;
}

class MythsViewModel extends Notifier<MythsState> {
  static const rounds = 10;
  static const toWin = 7;
  static const resultDelay = Duration(milliseconds: 900);

  Timer? _timer;

  @override
  MythsState build() {
    ref.onDispose(() => _timer?.cancel());
    return const MythsState();
  }

  void start() {
    _timer?.cancel();
    final deck = [...ref.read(catalogProvider).decks.myths]
      ..shuffle(ref.read(gameRandomProvider));
    state = MythsState(started: true, deck: deck.take(rounds).toList());
  }

  /// ¿Es correcto decir que la tarjeta actual es [saysTrue]? (sin responder).
  bool? wouldBeRight(bool saysTrue) {
    final card = state.current;
    return card == null ? null : saysTrue == card.isTrue;
  }

  /// Responde la tarjeta actual. Devuelve si acertó (o `null` si ya no hay).
  bool? answer(bool saysTrue) {
    final card = state.current;
    if (card == null || state.result != null) return null;
    final right = saysTrue == card.isTrue;
    state = MythsState(
      started: true,
      deck: state.deck,
      index: state.index + 1,
      correct: state.correct + (right ? 1 : 0),
      mistakes: state.mistakes + (right ? 0 : 1),
      last: (card, right),
    );
    if (state.done) _timer = Timer(resultDelay, _finish);
    return right;
  }

  void _finish() {
    final correct = state.correct;
    final won = correct >= toWin;
    state = MythsState(
      started: true,
      deck: state.deck,
      index: state.index,
      correct: correct,
      mistakes: state.mistakes,
      last: state.last,
      result: GameResult(
        won: won,
        score: correct,
        stars: !won
            ? 0
            : correct >= rounds
            ? 3
            : correct >= rounds - 2
            ? 2
            : 1,
        summary: won
            ? '¡Acertaste $correct de $rounds! Ya sabes separar los mitos de las verdades.'
            : 'Acertaste $correct de $rounds. Necesitas $toWin para ganar.',
      ),
    );
  }
}

final mythsProvider = NotifierProvider.autoDispose<MythsViewModel, MythsState>(
  MythsViewModel.new,
);
