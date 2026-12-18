import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/mascot/rio_mascot.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../data/models/game.dart';
import '../common/game_scaffold.dart';
import '../../../viewmodels/content_view_model.dart';
import '../../../viewmodels/games/word_search_view_model.dart';
import '../../../viewmodels/games/game_session.dart';

/// Minijuego "Encuentra Palabras".
class WordSearchGame extends ConsumerStatefulWidget {
  const WordSearchGame({super.key});

  @override
  ConsumerState<WordSearchGame> createState() => _WordSearchGameState();
}

class _WordSearchGameState extends ConsumerState<WordSearchGame> {
  static const _size = WordSearchViewModel.size;
  static const _colors = [
    Color(0xFF38B7EE),
    Color(0xFF4CC371),
    Color(0xFFF6CF4E),
    Color(0xFFB98AF5),
    Color(0xFFFF8FA3),
    Color(0xFF48C9A0),
  ];

  late final game = ref.read(catalogProvider).gameById(GameId.palabras)!;
  late final WordSearchViewModel _vm = ref.read(wordSearchProvider.notifier);

  Cell? _cellAt(Offset p, double cell) {
    final r = (p.dy / cell).floor(), c = (p.dx / cell).floor();
    if (r < 0 || c < 0 || r >= _size || c >= _size) return null;
    return (r, c);
  }

  void _panStart(Offset p, double cell) {
    final c = _cellAt(p, cell);
    if (c != null && _vm.beginSelection(c)) HapticFeedback.selectionClick();
  }

  void _panUpdate(Offset p, double cell) {
    final c = _cellAt(p, cell);
    if (c != null && _vm.extendSelection(c)) HapticFeedback.selectionClick();
  }

  void _panEnd() {
    final matched = _vm.endSelection();
    if (matched == null) return;
    matched ? HapticFeedback.mediumImpact() : HapticFeedback.heavyImpact();
  }

  Future<void> _finish(GameResult r) async {
    final again = await finishGame(
      context,
      ref,
      game: game,
      won: r.won,
      score: r.score,
      stars: r.stars,
      summary: r.summary,
    );
    if (!mounted) return;
    if (again) {
      _vm.start();
    } else {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(wordSearchProvider.select((s) => s.result), (prev, r) {
      if (r != null && prev == null) _finish(r);
    });
    final s = ref.watch(wordSearchProvider);
    if (!s.started) {
      return GameScaffold(
        game: game,
        body: GameIntro(
          game: game,
          onStart: _vm.start,
          instructions: const [
            'Hay ${WordSearchViewModel.wordCount} palabras del río escondidas en la sopa de letras.',
            'Arrastra el dedo en línea recta: horizontal, vertical o diagonal.',
            'Tienes ${WordSearchViewModel.seconds ~/ 60} minutos para encontrarlas todas.',
          ],
        ),
      );
    }
    final t = Theme.of(context).textTheme;
    final foundWords = s.foundWords;
    final grid = s.grid!;
    final words = s.words;
    return GameScaffold(
      game: game,
      inProgress: !s.over,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          GameHud(
            seconds: s.left,
            progress: '${s.found.length}/${words.length}',
            progressIcon: Icons.spellcheck_rounded,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, w) in words.indexed)
                AnimatedContainer(
                  duration: AppMotion.of(context, AppMotion.medium),
                  curve: AppMotion.easeOut,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: foundWords.contains(w)
                        ? _colors[i % _colors.length].withValues(alpha: 0.25)
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: foundWords.contains(w)
                          ? _colors[i % _colors.length]
                          : AppColors.outline,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (foundWords.contains(w)) ...[
                        Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: AppColors.greenDeep,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        w,
                        style: t.labelMedium?.copyWith(
                          color: AppColors.ink,
                          letterSpacing: 1,
                          decoration: foundWords.contains(w)
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Shake(
            trigger: s.mistakes,
            child: AppCard(
              padding: const EdgeInsets.all(10),
              child: AspectRatio(
                aspectRatio: 1,
                child: LayoutBuilder(
                  builder: (context, c) {
                    final cell = c.maxWidth / _size;
                    return GestureDetector(
                      onPanStart: (d) => _panStart(d.localPosition, cell),
                      onPanUpdate: (d) => _panUpdate(d.localPosition, cell),
                      onPanEnd: (_) => _panEnd(),
                      onPanCancel: _panEnd,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _HighlightPainter(
                                cell: cell,
                                found: [
                                  for (final f in s.found)
                                    (
                                      f.cells,
                                      _colors[f.order % _colors.length],
                                    ),
                                ],
                                selection: s.selection,
                              ),
                            ),
                          ),
                          for (var r = 0; r < _size; r++)
                            for (var col = 0; col < _size; col++)
                              Positioned(
                                left: col * cell,
                                top: r * cell,
                                width: cell,
                                height: cell,
                                child: Center(
                                  child: AnimatedScale(
                                    scale: s.selection.contains((r, col))
                                        ? 1.2
                                        : 1,
                                    duration: AppMotion.of(
                                      context,
                                      const Duration(milliseconds: 100),
                                    ),
                                    child: Text(
                                      grid.letters[r][col],
                                      style: t.titleMedium?.copyWith(
                                        fontSize: cell * 0.46,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          RioSays(
            mood: s.found.isEmpty ? MascotMood.thinking : MascotMood.happy,
            message: s.found.isEmpty
                ? '¡Pista! Algunas palabras están en diagonal. Puedes arrastrar en cualquier sentido.'
                : '¡Encontraste “${s.found.last.word}”! Sigue buscando.',
          ),
        ],
      ),
    );
  }
}

class _HighlightPainter extends CustomPainter {
  _HighlightPainter({
    required this.cell,
    required this.found,
    required this.selection,
  });

  final double cell;
  final List<(List<Cell>, Color)> found;
  final List<Cell> selection;

  Offset _center(Cell c) => Offset((c.$2 + 0.5) * cell, (c.$1 + 0.5) * cell);

  void _capsule(Canvas canvas, List<Cell> cells, Color color) {
    if (cells.isEmpty) return;
    canvas.drawLine(
      _center(cells.first),
      _center(cells.last),
      Paint()
        ..color = color
        ..strokeWidth = cell * 0.8
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final (cells, color) in found) {
      _capsule(canvas, cells, color.withValues(alpha: 0.45));
    }
    _capsule(canvas, selection, AppColors.cyan.withValues(alpha: 0.4));
  }

  @override
  bool shouldRepaint(_HighlightPainter old) => true;
}
