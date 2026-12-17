import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/chunky_button.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../core/widgets/pressable.dart';
import '../../../data/models/game.dart';
import '../../../data/models/place.dart';
import '../common/game_scaffold.dart';
import '../../../viewmodels/content_view_model.dart';
import '../../../viewmodels/games/puzzle_view_model.dart';
import '../../../viewmodels/games/game_session.dart';

/// Minijuego "Rompecabezas del Río": fotos reales de los sectores.
class RiverPuzzleGame extends ConsumerStatefulWidget {
  const RiverPuzzleGame({super.key});

  @override
  ConsumerState<RiverPuzzleGame> createState() => _RiverPuzzleGameState();
}

class _RiverPuzzleGameState extends ConsumerState<RiverPuzzleGame> {
  static const _n = PuzzleViewModel.size;

  late final game = ref.read(catalogProvider).gameById(GameId.rompecabezas)!;
  late final PuzzleViewModel _vm = ref.read(puzzleProvider.notifier);

  /// "Ver foto" presionado (estado visual efímero).
  bool _peek = false;

  void _tap(int pos) {
    if (_vm.tap(pos)) HapticFeedback.selectionClick();
  }

  void _onChange(PuzzleState? prev, PuzzleState next) {
    if (next.solved && prev?.solved != true) HapticFeedback.mediumImpact();
    if (next.result != null && prev?.result == null) _finish(next.result!);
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
      setState(() => _peek = false);
      _vm.start();
    } else {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(puzzleProvider, _onChange);
    final s = ref.watch(puzzleProvider);
    if (!s.started) {
      return GameScaffold(
        game: game,
        body: GameIntro(
          game: game,
          onStart: _vm.start,
          instructions: const [
            'Una foto real de un sector de Loja se rompió en 9 piezas.',
            'Toca una pieza junto al espacio vacío para deslizarla.',
            'Mantén presionado “Ver foto” si necesitas una pista.',
          ],
        ),
      );
    }
    final puzzle = s.puzzle!, place = s.place!, photo = s.photo!;
    final solved = s.solved;
    final t = Theme.of(context).textTheme;
    return GameScaffold(
      game: game,
      inProgress: !solved,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          GameHud(
            seconds: s.seconds,
            countdown: false,
            progress: '${s.moves} mov.',
            progressIcon: Icons.touch_app_outlined,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('¿Qué lugar es?', style: t.titleMedium),
                    Text(
                      solved
                          ? '${place.code} • ${place.name}'
                          : 'Pista: ${place.zone.label} • río ${place.river.shortLabel}',
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTapDown: (_) => setState(() => _peek = true),
                onTapUp: (_) => setState(() => _peek = false),
                onTapCancel: () => setState(() => _peek = false),
                child: Pill(
                  label: 'Ver foto',
                  icon: Icons.visibility_outlined,
                  color: AppColors.cyanSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AspectRatio(
            aspectRatio: 1,
            child: LayoutBuilder(
              builder: (context, c) {
                final size = c.maxWidth;
                final tile = size / _n;
                return ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: ColoredBox(
                    color: const Color(0xFF0B2236),
                    child: Stack(
                      children: [
                        for (var id = 0; id < _n * _n; id++)
                          if (id != puzzle.blank || solved)
                            _tilePositioned(
                              puzzle,
                              photo,
                              solved,
                              id,
                              tile,
                              size,
                            ),
                        // Pista: la foto completa encima mientras se mantiene presionado.
                        IgnorePointer(
                          child: AnimatedOpacity(
                            opacity: _peek || solved ? 1 : 0,
                            duration: AppMotion.of(context, AppMotion.medium),
                            curve: AppMotion.easeOut,
                            child: Image.asset(
                              photo.asset,
                              fit: BoxFit.cover,
                              width: size,
                              height: size,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: AppMotion.of(context, AppMotion.medium),
            child: solved
                ? EntranceFade(
                    key: const ValueKey('done'),
                    child: AppCard(
                      color: AppColors.mintSoft,
                      child: Text(
                        '¡Lo armaste! ${photo.caption}.',
                        style: t.bodyMedium?.copyWith(color: AppColors.ink),
                      ),
                    ),
                  )
                : ChunkyButton(
                    key: const ValueKey('reset'),
                    label: 'Otra foto',
                    tone: ChunkyTone.soft,
                    leading: Icons.shuffle_rounded,
                    onPressed: () {
                      setState(() => _peek = false);
                      _vm.start();
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _tilePositioned(
    SlidePuzzle puzzle,
    PlacePhoto photo,
    bool solved,
    int id,
    double tile,
    double size,
  ) {
    final pos = puzzle.positionOf(id);
    final r = pos ~/ _n, c = pos % _n;
    final hr = id ~/ _n, hc = id % _n; // parte de la foto que le toca
    return AnimatedPositioned(
      key: ValueKey(id),
      duration: AppMotion.of(context, const Duration(milliseconds: 170)),
      curve: AppMotion.easeOut,
      left: c * tile,
      top: r * tile,
      width: tile,
      height: tile,
      child: Pressable(
        haptic: false,
        scale: 0.96,
        onTap: () => _tap(pos),
        child: Padding(
          padding: EdgeInsets.all(solved ? 0 : 1.5),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(solved ? 0 : 8),
            child: OverflowBox(
              maxWidth: size,
              maxHeight: size,
              alignment: Alignment(
                -1 + 2 * hc / (_n - 1),
                -1 + 2 * hr / (_n - 1),
              ),
              child: Image.asset(
                photo.asset,
                fit: BoxFit.cover,
                width: size,
                height: size,
                cacheWidth: 900,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
