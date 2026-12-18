import 'dart:math' as math;

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riova/data/models/game_decks.dart';
import 'package:riova/viewmodels/games/detective_view_model.dart';
import 'package:riova/viewmodels/games/memory_view_model.dart';
import 'package:riova/viewmodels/games/myths_view_model.dart';
import 'package:riova/viewmodels/games/puzzle_view_model.dart';
import 'package:riova/viewmodels/games/quiz_view_model.dart';
import 'package:riova/viewmodels/games/recycle_view_model.dart';
import 'package:riova/viewmodels/games/rescue_view_model.dart';
import 'package:riova/viewmodels/games/water_path_view_model.dart';
import 'package:riova/viewmodels/games/word_search_view_model.dart';

import 'support/test_app.dart';

final decks = seedContent.decks;

/// Corre [body] con reloj falso y un contenedor ya cargado.
void _withGame(void Function(FakeAsync async, ProviderContainer c) body) {
  fakeAsync((async) {
    final deps = TestDeps(profile: testProfile);
    final c = ProviderContainer(overrides: deps.overrides);
    TestDeps.load(c);
    async.flushMicrotasks();
    body(async, c);
    c.dispose();
  });
}

void main() {
  group('Mazos en Firestore', () {
    test('mitos: mezcla de verdades y mitos con explicación', () {
      final deck = decks.myths;
      expect(deck.length, greaterThanOrEqualTo(MythsViewModel.rounds));
      expect(deck.where((m) => m.isTrue).length, greaterThanOrEqualTo(4));
      expect(deck.where((m) => !m.isTrue).length, greaterThanOrEqualTo(4));
      expect(deck.every((m) => m.why.isNotEmpty), isTrue);
    });

    test('recicla: cada tacho tiene residuos suficientes', () {
      for (final bin in WasteBin.values) {
        expect(
          decks.wastes.where((w) => w.bin == bin).length,
          greaterThanOrEqualTo(3),
          reason: bin.name,
        );
      }
      expect(decks.wastes.length, greaterThanOrEqualTo(RecycleViewModel.total));
    });

    test('memoria, detective, sopa y rescate tienen su contenido', () {
      expect(decks.nature.length, greaterThanOrEqualTo(MemoryViewModel.pairs));
      expect(decks.clues, hasLength(5));
      for (final clue in decks.clues) {
        expect(clue.answer, inInclusiveRange(0, clue.options.length - 1));
      }
      for (final set in decks.wordSets) {
        expect(set, hasLength(WordSearchViewModel.wordCount));
        expect(set.every((w) => w.length <= WordSearchViewModel.size), isTrue);
      }
      expect(decks.rescueTrash, isNotEmpty);
      expect(decks.rescueAnimals, isNotEmpty);
    });
  });

  test('rompecabezas: siempre mezclado, con solución, y solo mueve vecinos del hueco', () {
    for (var seed = 0; seed < 50; seed++) {
      final p = SlidePuzzle.shuffled(3, math.Random(seed));
      expect(p.isSolved, isFalse);
      expect(p.cells.toSet(), hasLength(9));
      // Paridad de inversiones + fila del hueco: para n impar, inversiones pares = resoluble.
      var inv = 0;
      final tiles = p.cells.where((t) => t != p.blank).toList();
      for (var i = 0; i < tiles.length; i++) {
        for (var j = i + 1; j < tiles.length; j++) {
          if (tiles[i] > tiles[j]) inv++;
        }
      }
      expect(inv.isEven, isTrue, reason: 'seed $seed');
    }
    final p = SlidePuzzle.shuffled(3, math.Random(1));
    final far = List.generate(
      9,
      (i) => i,
    ).firstWhere((i) => i != p.blankPos && !p.movable().contains(i));
    expect(p.move(far), isFalse);
    expect(p.move(p.movable().first), isTrue);
  });

  group('ViewModels de los minijuegos', () {
    test('quiz: 8 preguntas, 30 s cada una y gana con 5 aciertos', () {
      _withGame((async, c) {
        final vm = c.read(quizProvider.notifier);
        c.listen(quizProvider, (_, _) {});
        vm.start();
        expect(c.read(quizProvider).questions, hasLength(QuizViewModel.count));
        for (var i = 0; i < QuizViewModel.count; i++) {
          final q = c.read(quizProvider).question;
          // 5 bien, 1 mal y 2 sin responder (se acaba el tiempo).
          if (i < 5) {
            expect(vm.choose(q.answer), isTrue);
          } else if (i == 5) {
            expect(vm.choose((q.answer + 1) % q.options.length), isFalse);
          } else {
            async.elapse(QuizViewModel.perQuestion);
            expect(c.read(quizProvider).timedOut, isTrue);
          }
          expect(vm.choose(0), isNull, reason: 'ya respondida');
          // Tras leer la explicación, el niño toca "Siguiente".
          vm.next();
        }
        final r = c.read(quizProvider).result!;
        expect(r.won, isTrue);
        expect(r.score, 5);
      });
    });

    test('mitos: 10 tarjetas y resultado tras la última', () {
      _withGame((async, c) {
        final vm = c.read(mythsProvider.notifier);
        c.listen(mythsProvider, (_, _) {});
        vm.start();
        for (var i = 0; i < MythsViewModel.rounds; i++) {
          final card = c.read(mythsProvider).current!;
          // Acierta todas menos 4 → 6 de 10: pierde.
          vm.answer(i < 6 ? card.isTrue : !card.isTrue);
        }
        expect(c.read(mythsProvider).done, isTrue);
        expect(c.read(mythsProvider).result, isNull);
        async.elapse(MythsViewModel.resultDelay);
        final r = c.read(mythsProvider).result!;
        expect(r.won, isFalse);
        expect(r.score, 6);
      });
    });

    test('memoria: las cartas distintas se esconden y las parejas quedan', () {
      _withGame((async, c) {
        final vm = c.read(memoryProvider.notifier);
        c.listen(memoryProvider, (_, _) {});
        vm.start();
        final cards = c.read(memoryProvider).cards;
        expect(cards, hasLength(MemoryViewModel.pairs * 2));
        // Una pareja equivocada.
        final a = 0;
        final b = cards.indexWhere((x) => x.species != cards[a].species);
        expect(vm.flip(a), isFalse);
        expect(vm.flip(b), isFalse);
        expect(vm.flip(1), isNull, reason: 'bloqueado mientras se ven dos');
        async.elapse(MemoryViewModel.mismatchDelay);
        expect(c.read(memoryProvider).cards.where((x) => x.up), isEmpty);
        // Ahora todas las parejas.
        final done = <int>{};
        for (var i = 0; i < cards.length; i++) {
          if (done.contains(i)) continue;
          final j = cards.indexWhere(
            (x) => x.species == cards[i].species,
            i + 1,
          );
          vm.flip(i);
          expect(vm.flip(j), isTrue);
          done.addAll([i, j]);
        }
        expect(c.read(memoryProvider).done, isTrue);
        async.elapse(MemoryViewModel.resultDelay);
        expect(c.read(memoryProvider).result!.won, isTrue);
        expect(c.read(memoryProvider).moves, MemoryViewModel.pairs + 1);
      });
    });

    test('recicla: acierto avanza, error quita vida, 3 errores pierden', () {
      _withGame((async, c) {
        final vm = c.read(recycleProvider.notifier);
        c.listen(recycleProvider, (_, _) {});
        vm.start();
        final first = c.read(recycleProvider).current!;
        expect(vm.drop(first, first.bin), isTrue);
        expect(c.read(recycleProvider).sorted, 1);
        // La pausa congela el reloj.
        vm.setPaused(true);
        async.elapse(const Duration(seconds: 10));
        expect(c.read(recycleProvider).left, RecycleViewModel.seconds);
        vm.setPaused(false);
        for (var i = 0; i < RecycleViewModel.lives; i++) {
          final w = c.read(recycleProvider).current!;
          final wrong = WasteBin.values.firstWhere((b) => b != w.bin);
          expect(vm.drop(w, wrong), isFalse);
        }
        expect(c.read(recycleProvider).over, isTrue);
        async.elapse(RecycleViewModel.resultDelay);
        expect(c.read(recycleProvider).result!.won, isFalse);
      });
    });

    test(
      'rescata: la basura cae, se recoge y el tiempo termina la partida',
      () {
        _withGame((async, c) {
          final vm = c.read(rescueProvider.notifier);
          c.listen(rescueProvider, (_, _) {});
          vm.start();
          for (var i = 0; i < 30; i++) {
            vm.tick(0.1, 600);
          }
          final items = c.read(rescueProvider).items;
          expect(items, isNotEmpty);
          final trash = items.where((it) => it.trash).toList();
          if (trash.isNotEmpty) {
            expect(vm.tap(trash.first.id), isTrue);
            expect(c.read(rescueProvider).collected, 1);
          }
          vm.tick(RescueViewModel.duration, 600);
          final s = c.read(rescueProvider);
          expect(s.phase, RescuePhase.over);
          expect(s.result!.won, isFalse);
        });
      },
    );

    test('sopa de letras: encontrar todas las palabras gana', () {
      _withGame((async, c) {
        final vm = c.read(wordSearchProvider.notifier);
        c.listen(wordSearchProvider, (_, _) {});
        vm.start();
        final grid = c.read(wordSearchProvider).grid!;
        for (final w in grid.words) {
          (Cell, Cell)? at;
          for (var r = 0; r < grid.size && at == null; r++) {
            for (var col = 0; col < grid.size && at == null; col++) {
              for (final (dr, dc) in const [(0, 1), (1, 0), (1, 1), (-1, 1)]) {
                final er = r + dr * (w.length - 1),
                    ec = col + dc * (w.length - 1);
                if (er < 0 || er >= grid.size || ec < 0 || ec >= grid.size) {
                  continue;
                }
                if (grid.read(WordGrid.line((r, col), (er, ec))!) == w) {
                  at = ((r, col), (er, ec));
                  break;
                }
              }
            }
          }
          expect(at, isNotNull, reason: w);
          vm.beginSelection(at!.$1);
          vm.extendSelection(at.$2);
          expect(vm.endSelection(), isTrue, reason: w);
        }
        async.elapse(WordSearchViewModel.resultDelay);
        expect(c.read(wordSearchProvider).result!.won, isTrue);
      });
    });

    test('camino del agua: 3 niveles y estrellas al terminar', () {
      _withGame((async, c) {
        final vm = c.read(waterPathProvider.notifier);
        c.listen(waterPathProvider, (_, _) {});
        vm.start();
        for (var level = 0; level < WaterPathViewModel.sizes.length; level++) {
          final board = c.read(waterPathProvider).board!;
          // Gira cada pieza hasta su orientación original (resuelta).
          for (var i = 0; i < board.turns.length; i++) {
            for (var t = board.turns[i] % 4; t % 4 != 0; t++) {
              if (c.read(waterPathProvider).levelDone) break;
              vm.rotate(i);
            }
          }
          expect(c.read(waterPathProvider).levelDone, isTrue);
          vm.next();
        }
        final r = c.read(waterPathProvider).result!;
        expect(r.won, isTrue);
        expect(r.score, inInclusiveRange(3, 9));
      });
    });

    test('rompecabezas: deslizar mueve y suma movimientos', () {
      _withGame((async, c) {
        final vm = c.read(puzzleProvider.notifier);
        c.listen(puzzleProvider, (_, _) {});
        vm.start();
        final p = c.read(puzzleProvider).puzzle!;
        expect(vm.tap(p.movable().first), isTrue);
        expect(c.read(puzzleProvider).moves, 1);
        async.elapse(const Duration(seconds: 3));
        expect(c.read(puzzleProvider).seconds, 3);
      });
    });

    test('detective: lupa, pregunta, herramienta y 5 pistas para ganar', () {
      _withGame((async, c) {
        final vm = c.read(detectiveProvider.notifier);
        c.listen(detectiveProvider, (_, _) {});
        vm.start();
        DetectiveState s() => c.read(detectiveProvider);
        expect(vm.useLupa(), isTrue);
        expect(s().lupas, DetectiveViewModel.lupas - 1);
        // Herramienta antes de responder: no aplica.
        expect(vm.pickTool(s().clue.tool), isNull);
        final wrong = List.generate(s().clue.options.length, (i) => i)
            .firstWhere(
              (i) => i != s().clue.answer && !s().eliminated.contains(i),
            );
        expect(vm.answer(wrong), isFalse);
        expect(s().lives, DetectiveViewModel.lives - 1);
        for (var i = 0; i < s().clues.length; i++) {
          expect(vm.answer(s().clue.answer), isTrue);
          expect(vm.pickTool(s().clue.tool), isTrue);
          async.elapse(DetectiveViewModel.nextClueDelay);
        }
        final r = s().result!;
        expect(r.won, isTrue);
        expect(s().solved, hasLength(5));
      });
    });
  });
}
