import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/place.dart';
import '../content_view_model.dart';
import 'game_session.dart';

/// Estado de "¿Cuánto sabes de Loja?".
@immutable
class QuizState {
  const QuizState({
    this.started = false,
    this.questions = const [],
    this.index = 0,
    this.score = 0,
    this.picked,
    this.results = const [],
    this.result,
  });

  final bool started;
  final List<QuizQuestion> questions;
  final int index;
  final int score;

  /// Opción elegida en la pregunta actual (`-1` = se acabó el tiempo).
  final int? picked;

  /// Acierto/fallo de cada pregunta respondida.
  final List<bool> results;
  final GameResult? result;

  QuizQuestion get question => questions[index];
  bool get answered => picked != null;
  bool get timedOut => picked == -1;
  int get mistakes => results.where((r) => !r).length;
}

class QuizViewModel extends Notifier<QuizState> {
  static const count = 8;
  static const toWin = 5;
  static const perQuestion = Duration(seconds: 20);
  static const feedback = Duration(milliseconds: 1300);

  Timer? _timer;

  @override
  QuizState build() {
    ref.onDispose(() => _timer?.cancel());
    return const QuizState();
  }

  void start() {
    final bank = [...ref.read(catalogProvider).quizBank]
      ..shuffle(ref.read(gameRandomProvider));
    state = QuizState(started: true, questions: bank.take(count).toList());
    _armClock();
  }

  /// Responde la pregunta actual. Devuelve si fue correcta, o `null` si ya
  /// estaba respondida.
  bool? choose(int option) {
    if (!state.started || state.answered || state.result != null) return null;
    _timer?.cancel();
    final right = option == state.question.answer;
    state = QuizState(
      started: true,
      questions: state.questions,
      index: state.index,
      score: state.score + (right ? 1 : 0),
      picked: option,
      results: [...state.results, right],
    );
    _timer = Timer(feedback, _advance);
    return right;
  }

  void _armClock() {
    _timer?.cancel();
    _timer = Timer(perQuestion, () => choose(-1));
  }

  void _advance() {
    if (state.index + 1 < state.questions.length) {
      state = QuizState(
        started: true,
        questions: state.questions,
        index: state.index + 1,
        score: state.score,
        results: state.results,
      );
      _armClock();
      return;
    }
    final score = state.score;
    final won = score >= toWin;
    state = QuizState(
      started: true,
      questions: state.questions,
      index: state.index,
      score: score,
      picked: state.picked,
      results: state.results,
      result: GameResult(
        won: won,
        score: score,
        summary: won
            ? '¡Acertaste $score de $count! Eres un sabio de los ríos de Loja.'
            : 'Acertaste $score de $count. Necesitas $toWin para ganar. ¡Visita la Biblioteca del Agua!',
      ),
    );
  }
}

final quizProvider = NotifierProvider.autoDispose<QuizViewModel, QuizState>(
  QuizViewModel.new,
);
