import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/mascot/rio_mascot.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../data/models/game.dart';
import '../common/game_scaffold.dart';
import '../../../viewmodels/content_view_model.dart';
import '../../../viewmodels/games/memory_view_model.dart';
import '../../../viewmodels/games/game_session.dart';

/// Minijuego "Guardianes de la Naturaleza" (memoria).
class NatureMemoryGame extends ConsumerStatefulWidget {
  const NatureMemoryGame({super.key});

  @override
  ConsumerState<NatureMemoryGame> createState() => _NatureMemoryGameState();
}

class _NatureMemoryGameState extends ConsumerState<NatureMemoryGame> {
  static const _pairs = MemoryViewModel.pairs;
  late final game = ref.read(catalogProvider).gameById(GameId.guardianes)!;
  late final MemoryViewModel _vm = ref.read(memoryProvider.notifier);

  void _flip(int i) {
    final matched = _vm.flip(i);
    if (matched == null) return;
    HapticFeedback.selectionClick();
    if (matched) HapticFeedback.mediumImpact();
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
    ref.listen(memoryProvider.select((s) => s.result), (prev, r) {
      if (r != null && prev == null) _finish(r);
    });
    final s = ref.watch(memoryProvider);
    if (!s.started) {
      return GameScaffold(
        game: game,
        body: GameIntro(
          game: game,
          onStart: _vm.start,
          instructions: const [
            'Hay $_pairs parejas de plantas y animales escondidas.',
            'Toca dos cartas para darles la vuelta. Si son iguales, ¡las descubres!',
            'Cada pareja te enseña cómo ayuda al río.',
          ],
        ),
      );
    }
    final t = Theme.of(context).textTheme;
    final found = s.found;
    final lastFound = s.lastFound;
    final done = found == _pairs;
    return GameScaffold(
      game: game,
      inProgress: !done,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: GameHud(
              seconds: s.seconds,
              countdown: false,
              progress: '$found/$_pairs Parejas',
              progressIcon: Icons.eco_outlined,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text('Intentos: ${s.moves}', style: t.titleSmall),
                ),
                Flexible(
                  child: Text(
                    'Toca dos cartas',
                    style: t.bodySmall,
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: LayoutBuilder(
                builder: (context, c) {
                  const cols = 3;
                  final rows = (s.cards.length / cols).ceil();
                  const gap = 10.0;
                  final cellW = (c.maxWidth - gap * (cols - 1)) / cols;
                  final cellH = math.min(
                    (c.maxHeight - gap * (rows - 1)) / rows,
                    cellW * 1.25,
                  );
                  return GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      mainAxisSpacing: gap,
                      crossAxisSpacing: gap,
                      childAspectRatio: cellW / cellH,
                    ),
                    itemCount: s.cards.length,
                    itemBuilder: (context, i) =>
                        _MemoryCard(card: s.cards[i], onTap: () => _flip(i)),
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: SequentialSwap(
              child: RioSays(
                key: ValueKey(lastFound?.name),
                label: lastFound == null
                    ? 'Río dice:'
                    : '${lastFound.emoji} ${lastFound.name}:',
                mood: lastFound == null ? MascotMood.happy : MascotMood.wow,
                message: lastFound?.fact ?? '¡Encuentra a los guardianes de la naturaleza que viven junto al río!',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Carta que gira según `card.up`, con perspectiva.
class _MemoryCard extends StatefulWidget {
  const _MemoryCard({required this.card, required this.onTap});

  final MemoryCard card;
  final VoidCallback onTap;

  @override
  State<_MemoryCard> createState() => _MemoryCardState();
}

class _MemoryCardState extends State<_MemoryCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
    value: widget.card.up ? 1 : 0,
  );

  @override
  void didUpdateWidget(_MemoryCard old) {
    super.didUpdateWidget(old);
    final target = widget.card.up ? 1.0 : 0.0;
    if (_c.value != target) {
      if (AppMotion.reduced(context)) {
        _c.value = target;
      } else {
        _c.animateTo(target, curve: AppMotion.easeInOut);
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final card = widget.card;
    return Semantics(
      button: true,
      label: card.up || card.matched ? card.species.name : 'Carta oculta',
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: card.matched ? 0.95 : 1,
          duration: AppMotion.of(context, AppMotion.medium),
          curve: AppMotion.playful,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final angle = _c.value * math.pi;
              final front = angle > math.pi / 2;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0015)
                  ..rotateY(angle),
                child: front
                    ? Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()..rotateY(math.pi),
                        child: Container(
                          decoration: BoxDecoration(
                            color: card.matched
                                ? AppColors.mintSoft
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: card.matched
                                  ? AppColors.green
                                  : AppColors.outline,
                              width: card.matched ? 2.5 : 1.5,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                card.species.emoji,
                                style: const TextStyle(fontSize: 38),
                              ),
                              const SizedBox(height: 4),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: Text(
                                  card.species.name,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  style: t.labelMedium?.copyWith(
                                    color: AppColors.ink,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppColors.green, AppColors.greenDeep],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x2A136B33),
                              blurRadius: 8,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: RioMascot(
                            size: 40,
                            interactive: false,
                            idle: false,
                          ),
                        ),
                      ),
              );
            },
          ),
        ),
      ),
    );
  }
}
