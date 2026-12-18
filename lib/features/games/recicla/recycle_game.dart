import 'dart:async';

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
import '../../../viewmodels/games/recycle_view_model.dart';
import '../../../viewmodels/games/game_session.dart';
import '../../../data/models/game_decks.dart';
import '../../../core/presentation/content_style.dart';

/// Minijuego "Recicla en la Orilla": arrastrar residuos al tacho correcto.
class RecycleGame extends ConsumerStatefulWidget {
  const RecycleGame({super.key});

  @override
  ConsumerState<RecycleGame> createState() => _RecycleGameState();
}

class _RecycleGameState extends ConsumerState<RecycleGame> {
  static const _total = RecycleViewModel.total;

  late final game = ref.read(catalogProvider).gameById(GameId.recicla)!;
  late final RecycleViewModel _vm = ref.read(recycleProvider.notifier);

  void _drop(Waste w, WasteBin bin) {
    final right = _vm.drop(w, bin);
    if (right == null) return;
    right ? HapticFeedback.mediumImpact() : HapticFeedback.heavyImpact();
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
    ref.listen(recycleProvider.select((s) => s.result), (prev, r) {
      if (r != null && prev == null) _finish(r);
    });
    final s = ref.watch(recycleProvider);
    if (!s.started) {
      return GameScaffold(
        game: game,
        body: GameIntro(
          game: game,
          onStart: _vm.start,
          instructions: const [
            'Aparecen residuos que alguien dejó junto al río.',
            'Arrástralos con el dedo hasta el tacho correcto: orgánicos, plásticos, papel o vidrio.',
            'Clasifica los $_total en ${RecycleViewModel.seconds} segundos. ¡Cada error cuesta una vida!',
          ],
        ),
      );
    }
    final t = Theme.of(context).textTheme;
    final current = s.current;
    final drop = s.lastDrop;
    final hint = drop == null
        ? null
        : drop.right
        ? '¡Bien! ${drop.waste.name} va en ${drop.bin.label}.'
        : '¡Ups! ${drop.waste.name} no va en ${drop.bin.label}.';
    return GameScaffold(
      game: game,
      inProgress: !s.over,
      onPauseChanged: _vm.setPaused,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: GameHud(
              seconds: s.left,
              lives: s.lives,
              paused: s.paused,
              onPause: _vm.togglePause,
              progress: '${s.sorted}/$_total',
              progressIcon: Icons.recycling_rounded,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ProgressBar(
              value: s.sorted / _total,
              colors: const [AppColors.green, AppColors.cyan],
            ),
          ),
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Orilla del río de fondo.
                Positioned.fill(
                  child: CustomPaint(painter: _ShorePainter(s.sorted / _total)),
                ),
                if (current != null && !s.paused)
                  Draggable<Waste>(
                    key: ValueKey('${current.name}-${s.sorted}'),
                    data: current,
                    feedback: Material(
                      color: Colors.transparent,
                      child: Transform.scale(
                        scale: 1.15,
                        child: _WasteChip(w: current, lifted: true),
                      ),
                    ),
                    childWhenDragging: Opacity(
                      opacity: 0.25,
                      child: _WasteChip(w: current),
                    ),
                    onDragStarted: HapticFeedback.selectionClick,
                    child: EntranceFade(child: _WasteChip(w: current)),
                  ),
                if (s.paused) Text('Pausa', style: t.headlineSmall),
                Positioned(
                  left: 16,
                  right: 16,
                  top: 12,
                  child: SequentialSwap(
                    duration: AppMotion.medium,
                    child: hint == null
                        ? const RioSays(
                            message: '¡Arrastra cada residuo a su tacho!',
                            key: ValueKey('h0'),
                          )
                        : RioSays(
                            key: ValueKey(hint),
                            message: hint,
                            mood: drop!.right
                                ? MascotMood.cheer
                                : MascotMood.sad,
                          ),
                  ),
                ),
              ],
            ),
          ),
          Shake(
            trigger: s.mistakes,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
              child: Row(
                children: [
                  for (final bin in WasteBin.values)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: DragTarget<Waste>(
                          onWillAcceptWithDetails: (_) => true,
                          onAcceptWithDetails: (d) => _drop(d.data, bin),
                          builder: (context, candidates, _) => _BinView(
                            bin: bin,
                            hovering: candidates.isNotEmpty,
                            bounce: s.lastGoodBin == bin ? s.goodDrops : 0,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WasteChip extends StatelessWidget {
  const _WasteChip({required this.w, this.lifted = false});

  final Waste w;
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: const Color(0x330B2236),
            blurRadius: lifted ? 24 : 12,
            offset: Offset(0, lifted ? 12 : 5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(w.emoji, style: const TextStyle(fontSize: 54)),
          const SizedBox(height: 6),
          Text(
            w.name,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ],
      ),
    );
  }
}

class _BinView extends StatelessWidget {
  const _BinView({
    required this.bin,
    required this.hovering,
    required this.bounce,
  });

  final WasteBin bin;
  final bool hovering;
  final int bounce;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return TweenAnimationBuilder<double>(
      // Rebote corto cada vez que recibe un residuo correcto.
      key: ValueKey(bounce),
      tween: Tween(begin: bounce == 0 ? 1 : 1.18, end: 1),
      duration: AppMotion.of(context, const Duration(milliseconds: 420)),
      curve: AppMotion.playful,
      builder: (context, s, child) => Transform.scale(scale: s, child: child),
      child: AnimatedScale(
        scale: hovering ? 1.08 : 1,
        duration: AppMotion.of(context, AppMotion.fast),
        curve: AppMotion.easeOut,
        child: Container(
          height: 118,
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
          decoration: BoxDecoration(
            color: bin.color,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(14),
              bottom: Radius.circular(22),
            ),
            border: Border(bottom: BorderSide(color: bin.dark, width: 6)),
            boxShadow: hovering
                ? [
                    BoxShadow(
                      color: bin.color.withValues(alpha: 0.6),
                      blurRadius: 18,
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                height: 6,
                width: 40,
                decoration: BoxDecoration(
                  color: bin.dark,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Text(bin.emoji, style: const TextStyle(fontSize: 30)),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  bin.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: t.labelMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Orilla con pasto y el río abajo; el agua se aclara al reciclar.
class _ShorePainter extends CustomPainter {
  _ShorePainter(this.clean);
  final double clean;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFEAF6EC),
    );
    final water = Color.lerp(
      const Color(0xFF9AA77A),
      const Color(0xFF47C0EA),
      clean,
    )!;
    final river = Path()
      ..moveTo(0, h * 0.78)
      ..quadraticBezierTo(w * 0.5, h * 0.7, w, h * 0.8)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(river, Paint()..color = water.withValues(alpha: 0.55));
    final grass = Paint()..color = const Color(0xFFBFE5C6);
    for (var i = 0; i < 9; i++) {
      canvas.drawCircle(Offset(w * (i / 8), h * 0.74), 22, grass);
    }
  }

  @override
  bool shouldRepaint(_ShorePainter old) => old.clean != clean;
}
