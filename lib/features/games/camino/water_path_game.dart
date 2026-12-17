import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/mascot/rio_mascot.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/chunky_button.dart';
import '../../../data/models/game.dart';
import '../common/game_scaffold.dart';
import '../../../viewmodels/content_view_model.dart';
import '../../../viewmodels/games/water_path_view_model.dart';
import '../../../viewmodels/games/game_session.dart';

/// Minijuego "El Camino del Agua".
class WaterPathGame extends ConsumerStatefulWidget {
  const WaterPathGame({super.key});

  @override
  ConsumerState<WaterPathGame> createState() => _WaterPathGameState();
}

class _WaterPathGameState extends ConsumerState<WaterPathGame> {
  static const _sizes = WaterPathViewModel.sizes;
  late final game = ref.read(catalogProvider).gameById(GameId.camino)!;
  late final WaterPathViewModel _vm = ref.read(waterPathProvider.notifier);

  void _rotate(int i) {
    final solved = _vm.rotate(i);
    if (solved == null) return;
    HapticFeedback.selectionClick();
    if (solved) HapticFeedback.mediumImpact();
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
    ref.listen(waterPathProvider.select((s) => s.result), (prev, r) {
      if (r != null && prev == null) _finish(r);
    });
    final s = ref.watch(waterPathProvider);
    if (!s.started) {
      return GameScaffold(
        game: game,
        body: GameIntro(
          game: game,
          onStart: _vm.start,
          instructions: const [
            'El agua nace en la montaña (arriba a la izquierda).',
            'Toca las piezas para girarlas hasta formar un camino sin cortes.',
            'Lleva el agua hasta el río Zamora (abajo a la derecha). ¡Hay 3 niveles!',
          ],
        ),
      );
    }

    final board = s.board!;
    final levelDone = s.levelDone;
    final t = Theme.of(context).textTheme;
    final flow = board.flow();
    final maxDist = flow.values.fold<int>(0, math.max);
    return GameScaffold(
      game: game,
      inProgress: !levelDone || !s.lastLevel,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          GameHud(
            progress: 'Nivel ${s.level + 1}/${_sizes.length}',
            progressIcon: Icons.layers_outlined,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const RioMascot(size: 44, interactive: false),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  levelDone
                      ? '¡El agua llegó al río! 🎉'
                      : 'Movimientos: ${s.moves}  •  Gira las piezas',
                  style: t.titleSmall,
                ),
              ),
              Text('⭐ ${s.stars}', style: t.titleMedium),
            ],
          ),
          const SizedBox(height: 10),
          // Nacimiento
          Row(
            children: [
              _Endpoint(
                icon: Icons.landscape_rounded,
                label: 'Nacimiento',
                color: AppColors.greenDeep,
                active: true,
              ),
            ],
          ),
          AppCard(
            padding: const EdgeInsets.all(8),
            color: const Color(0xFF9ED39F),
            child: AspectRatio(
              aspectRatio: 1,
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: board.size,
                ),
                itemCount: board.size * board.size,
                itemBuilder: (context, i) => _PipeTile(
                  base: board.base[i],
                  turns: board.turns[i],
                  wet: flow.containsKey(i),
                  delay: maxDist == 0 ? 0 : (flow[i] ?? 0) / maxDist,
                  source: i == 0,
                  onTap: () => _rotate(i),
                ),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _Endpoint(
                icon: Icons.water_rounded,
                label: 'Río Zamora',
                color: AppColors.zamora,
                active: levelDone,
              ),
            ],
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: AppMotion.of(context, AppMotion.medium),
            child: levelDone
                ? ChunkyButton(
                    key: const ValueKey('next'),
                    label: !s.lastLevel
                        ? 'Siguiente nivel'
                        : '¡Terminar misión!',
                    tone: ChunkyTone.green,
                    trailing: Icons.arrow_forward_rounded,
                    onPressed: _vm.next,
                  )
                : ChunkyButton(
                    key: const ValueKey('reset'),
                    label: 'Nuevo tablero',
                    tone: ChunkyTone.soft,
                    leading: Icons.shuffle_rounded,
                    onPressed: _vm.reshuffle,
                  ),
          ),
        ],
      ),
    );
  }
}

class _Endpoint extends StatelessWidget {
  const _Endpoint({
    required this.icon,
    required this.label,
    required this.color,
    required this.active,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.medium),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? color : AppColors.surfaceBlue,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: active ? Colors.white : AppColors.inkSoft,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: active ? Colors.white : AppColors.inkSoft),
            ),
          ],
        ),
      ),
    );
  }
}

class _PipeTile extends StatelessWidget {
  const _PipeTile({
    required this.base,
    required this.turns,
    required this.wet,
    required this.delay,
    required this.source,
    required this.onTap,
  });

  final int base;
  final int turns;
  final bool wet;
  final double delay;
  final bool source;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: wet ? 'Pieza con agua' : 'Pieza seca',
      child: GestureDetector(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: AnimatedRotation(
            turns: turns / 4,
            duration: AppMotion.of(context, AppMotion.fast),
            curve: AppMotion.easeOut,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: wet ? 1 : 0),
              // El agua avanza pieza por pieza según su distancia.
              duration: AppMotion.of(
                context,
                Duration(milliseconds: 220 + (delay * 360).round()),
              ),
              curve: AppMotion.easeOut,
              builder: (context, w, _) =>
                  CustomPaint(painter: _PipePainter(base, w, source)),
            ),
          ),
        ),
      ),
    );
  }
}

class _PipePainter extends CustomPainter {
  _PipePainter(this.mask, this.wet, this.source);

  final int mask;
  final double wet;
  final bool source;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(10),
    );
    canvas.drawRRect(r, Paint()..color = const Color(0xFF7FC781));
    canvas.drawCircle(
      size.center(Offset.zero).translate(-size.width * 0.3, -size.height * 0.3),
      3,
      Paint()..color = const Color(0xFF6AB66E),
    );

    final c = size.center(Offset.zero);
    final width = size.width * 0.34;
    final channel = Paint()
      ..color = const Color(0xFFD9C08E)
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    final water = Paint()
      ..color = Color.lerp(const Color(0xFFD9C08E), AppColors.cyan, wet)!
      ..strokeWidth = width * 0.62
      ..strokeCap = StrokeCap.round;
    final ends = <Offset>[
      if (mask & Pipe.n != 0) Offset(c.dx, 0),
      if (mask & Pipe.e != 0) Offset(size.width, c.dy),
      if (mask & Pipe.s != 0) Offset(c.dx, size.height),
      if (mask & Pipe.w != 0) Offset(0, c.dy),
    ];
    for (final e in ends) {
      canvas.drawLine(c, e, channel);
    }
    for (final e in ends) {
      canvas.drawLine(c, e, water);
    }
    if (wet > 0.5) {
      canvas.drawCircle(
        c.translate(-width * 0.12, -width * 0.12),
        width * 0.1,
        Paint()..color = Colors.white.withValues(alpha: 0.7),
      );
    }
    if (source) {
      canvas.drawCircle(c, width * 0.42, Paint()..color = AppColors.blue);
    }
  }

  @override
  bool shouldRepaint(_PipePainter old) => old.mask != mask || old.wet != wet;
}
