import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../content_view_model.dart';
import 'game_session.dart';

typedef Cell = (int, int);

/// Sopa de letras: lógica pura, separada de la UI.
class WordGrid {
  WordGrid._(this.size, this.letters, this.words);

  final int size;
  final List<List<String>> letters;
  final List<String> words;

  static const _dirs = [(0, 1), (1, 0), (1, 1), (-1, 1)];
  static const _alphabet = 'ABCDEFGHIJLMNOPRSTUVZÑ';

  factory WordGrid.generate(List<String> words, int size, math.Random rnd) {
    while (true) {
      final grid = List.generate(size, (_) => List<String>.filled(size, ''));
      var ok = true;
      for (final word in ([
        ...words,
      ]..sort((a, b) => b.length.compareTo(a.length)))) {
        var placed = false;
        for (var attempt = 0; attempt < 300 && !placed; attempt++) {
          final (dr, dc) = _dirs[rnd.nextInt(_dirs.length)];
          final r0 = rnd.nextInt(size), c0 = rnd.nextInt(size);
          final rEnd = r0 + dr * (word.length - 1),
              cEnd = c0 + dc * (word.length - 1);
          if (rEnd < 0 || rEnd >= size || cEnd < 0 || cEnd >= size) continue;
          var fits = true;
          for (var i = 0; i < word.length; i++) {
            final cur = grid[r0 + dr * i][c0 + dc * i];
            if (cur.isNotEmpty && cur != word[i]) {
              fits = false;
              break;
            }
          }
          if (!fits) continue;
          for (var i = 0; i < word.length; i++) {
            grid[r0 + dr * i][c0 + dc * i] = word[i];
          }
          placed = true;
        }
        if (!placed) {
          ok = false;
          break;
        }
      }
      if (!ok) continue;
      for (final row in grid) {
        for (var c = 0; c < size; c++) {
          if (row[c].isEmpty) row[c] = _alphabet[rnd.nextInt(_alphabet.length)];
        }
      }
      return WordGrid._(size, grid, words);
    }
  }

  /// Celdas en línea recta entre [a] y [b], o `null` si no es una línea
  /// horizontal, vertical o diagonal.
  static List<Cell>? line(Cell a, Cell b) {
    final dr = b.$1 - a.$1, dc = b.$2 - a.$2;
    if (dr != 0 && dc != 0 && dr.abs() != dc.abs()) return null;
    final steps = math.max(dr.abs(), dc.abs());
    final sr = dr.sign, sc = dc.sign;
    return [for (var i = 0; i <= steps; i++) (a.$1 + sr * i, a.$2 + sc * i)];
  }

  String read(List<Cell> cells) => cells.map((c) => letters[c.$1][c.$2]).join();

  /// Palabra que coincide con la selección (en cualquier sentido).
  String? match(List<Cell> cells, Set<String> found) {
    final s = read(cells);
    final rev = s.split('').reversed.join();
    for (final w in words) {
      if (!found.contains(w) && (w == s || w == rev)) return w;
    }
    return null;
  }
}

/// Palabra encontrada, con su trazo en la sopa.
@immutable
class FoundWord {
  const FoundWord(this.word, this.cells, this.order);
  final String word;
  final List<Cell> cells;

  /// En qué orden se encontró (la vista elige el color con esto).
  final int order;
}

/// Estado de "Encuentra Palabras".
@immutable
class WordSearchState {
  const WordSearchState({
    this.grid,
    this.found = const [],
    this.anchor,
    this.selection = const [],
    this.left = WordSearchViewModel.seconds,
    this.mistakes = 0,
    this.over = false,
    this.result,
  });

  final WordGrid? grid;
  final List<FoundWord> found;
  final Cell? anchor;
  final List<Cell> selection;
  final int left;
  final int mistakes;
  final bool over;
  final GameResult? result;

  bool get started => grid != null;
  List<String> get words => grid?.words ?? const [];
  Set<String> get foundWords => {for (final f in found) f.word};

  WordSearchState copyWith({
    List<FoundWord>? found,
    Cell? Function()? anchor,
    List<Cell>? selection,
    int? left,
    int? mistakes,
    bool? over,
    GameResult? result,
  }) => WordSearchState(
    grid: grid,
    found: found ?? this.found,
    anchor: anchor == null ? this.anchor : anchor(),
    selection: selection ?? this.selection,
    left: left ?? this.left,
    mistakes: mistakes ?? this.mistakes,
    over: over ?? this.over,
    result: result ?? this.result,
  );
}

class WordSearchViewModel extends Notifier<WordSearchState> {
  static const size = 9;
  static const seconds = 180;
  static const wordCount = 6;
  static const resultDelay = Duration(milliseconds: 400);

  Timer? _clock;
  Timer? _reveal;

  @override
  WordSearchState build() {
    ref.onDispose(_stopTimers);
    return const WordSearchState();
  }

  void _stopTimers() {
    _clock?.cancel();
    _reveal?.cancel();
  }

  void start() {
    final rand = ref.read(gameRandomProvider);
    // Solo palabras que caben en la sopa.
    final sets = [
      for (final set in ref.read(catalogProvider).decks.wordSets)
        [
          for (final w in set)
            if (w.length >= 2 && w.length <= size) w.toUpperCase(),
        ],
    ].where((s) => s.isNotEmpty).toList();
    if (sets.isEmpty) return;
    _stopTimers();
    final words = sets[rand.nextInt(sets.length)];
    state = WordSearchState(grid: WordGrid.generate(words, size, rand));
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      state = state.copyWith(left: state.left - 1);
      if (state.left <= 0) _end(false);
    });
  }

  /// Empieza a marcar desde [c]. Devuelve si se empezó.
  bool beginSelection(Cell c) {
    if (!state.started || state.over) return false;
    state = state.copyWith(anchor: () => c, selection: [c]);
    return true;
  }

  /// Extiende la marca hasta [c] (solo en línea recta). Devuelve si cambió.
  bool extendSelection(Cell c) {
    final a = state.anchor;
    if (a == null) return false;
    final line = WordGrid.line(a, c);
    if (line == null || line.length == state.selection.length) return false;
    state = state.copyWith(selection: line);
    return true;
  }

  /// Suelta el dedo: `true` si formó una palabra, `false` si no, `null` si
  /// no había nada que revisar.
  bool? endSelection() {
    final selection = state.selection;
    final grid = state.grid;
    bool? matched;
    var found = state.found;
    var mistakes = state.mistakes;
    if (grid != null && selection.length > 1 && !state.over) {
      final word = grid.match(selection, state.foundWords);
      matched = word != null;
      if (word != null) {
        found = [...found, FoundWord(word, selection, found.length)];
      } else {
        mistakes++;
      }
    }
    state = state.copyWith(
      found: found,
      mistakes: mistakes,
      anchor: () => null,
      selection: const [],
    );
    if (grid != null && found.length == grid.words.length) _end(true);
    return matched;
  }

  void _end(bool won) {
    if (state.over) return;
    _clock?.cancel();
    state = state.copyWith(over: true);
    final found = state.found.length, total = state.words.length;
    final left = state.left;
    _reveal = Timer(resultDelay, () {
      state = state.copyWith(
        result: GameResult(
          won: won,
          score: found * 100 + left,
          // Segundos de sobra de los 180.
          stars: !won
              ? 0
              : left >= 90
              ? 3
              : left >= 45
              ? 2
              : 1,
          summary: won
              ? '¡Encontraste las $total palabras con ${left}s de sobra!'
              : 'Encontraste $found de $total palabras. ¡Inténtalo otra vez!',
        ),
      );
    });
  }
}

final wordSearchProvider =
    NotifierProvider.autoDispose<WordSearchViewModel, WordSearchState>(
      WordSearchViewModel.new,
    );
