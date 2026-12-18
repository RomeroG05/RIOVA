import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/mascot/rio_mascot.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../data/models/game.dart';
import '../common/game_scaffold.dart';
import '../../../viewmodels/content_view_model.dart';
import '../../../viewmodels/games/rescue_view_model.dart';
import '../../../viewmodels/games/game_session.dart';

/// Minijuego "Rescata el Río".
class RescueRiverGame extends ConsumerStatefulWidget {
  const RescueRiverGame({super.key});

  @override
  ConsumerState<RescueRiverGame> createState() => _RescueRiverGameState();
}

class _RescueRiverGameState extends ConsumerState<RescueRiverGame>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _goal = RescueViewModel.goal;

  late final game = ref.read(catalogProvider).gameById(GameId.rescata)!;
  late final RescueViewModel _vm = ref.read(rescueProvider.notifier);

  /// Reloj de cuadros: le pasa el tiempo transcurrido al ViewModel.
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  double _height = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _vm.setPaused(true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    super.dispose();
  }

  void _start() {
    _vm.start();
    _last = Duration.zero;
    if (!_ticker.isActive) _ticker.start();
  }

  void _tick(Duration elapsed) {
    final dt = _last == Duration.zero
        ? 0.0
        : (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    _vm.tick(dt, _height);
  }

  void _tap(RescueItem it) {
    final trash = _vm.tap(it.id);
    if (trash == null) return;
    trash ? HapticFeedback.lightImpact() : HapticFeedback.heavyImpact();
  }

  Future<void> _finish(GameResult r) async {
    _ticker.stop();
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
      _start();
    } else {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(rescueProvider.select((s) => s.result), (prev, r) {
      if (r != null && prev == null) _finish(r);
    });
    final s = ref.watch(rescueProvider);
    final t = Theme.of(context).textTheme;
    if (s.phase == RescuePhase.intro) {
      return GameScaffold(
        game: game,
        body: GameIntro(
          game: game,
          onStart: _start,
          instructions: const [
            'La basura baja flotando por el río Malacatos.',
            'Toca la basura para recogerla. Necesitas $_goal en ${RescueViewModel.duration ~/ 1} segundos.',
            '¡No toques a los peces, patos, ranas ni tortugas! Pierdes una vida.',
          ],
        ),
      );
    }
    final cleanliness = s.cleanliness;

    return GameScaffold(
      game: game,
      inProgress: s.playing,
      onPauseChanged: _vm.setPaused,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Shake(
              trigger: s.hurt,
              child: GameHud(
                paused: s.paused,
                onPause: _vm.togglePause,
                seconds: s.time.ceil().clamp(0, 999),
                lives: s.lives,
                progress: '${s.collected}/$_goal',
                progressIcon: Icons.delete_outline_rounded,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text('Río limpio', style: t.labelMedium),
                const SizedBox(width: 10),
                Expanded(
                  child: ProgressBar(
                    value: cleanliness,
                    colors: const [AppColors.cyan, AppColors.green],
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${(cleanliness * 100).round()}%',
                  style: t.titleSmall?.copyWith(color: AppColors.teal),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: LayoutBuilder(
                  builder: (context, c) {
                    _height = c.maxHeight;
                    return Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _RiverPainter(cleanliness, s.clock),
                          ),
                        ),
                        for (final it in s.items) _buildItem(it, c.maxWidth),
                        if (s.paused)
                          Positioned.fill(
                            child: ColoredBox(
                              color: const Color(0x990B2236),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const RioMascot(
                                      size: 80,
                                      mood: MascotMood.thinking,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Pausa',
                                      style: t.headlineSmall?.copyWith(
                                        color: Colors.white,
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () => _vm.setPaused(false),
                                      child: const Text(
                                        'Continuar',
                                        style: TextStyle(color: Colors.white),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItem(RescueItem it, double width) {
    final pop = it.pop;
    final scale = pop == null ? 1.0 : 1 + pop * 0.5;
    final opacity = pop == null ? 1.0 : (1 - pop).clamp(0.0, 1.0);
    return Positioned(
      key: ValueKey(it.id),
      left: it.x * width - 30,
      top: it.y - 30,
      width: 60,
      height: 60,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _tap(it),
        child: Opacity(
          opacity: opacity,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Transform.rotate(
                angle: math.sin(it.phase + it.y / 60) * 0.25,
                child: Transform.scale(
                  scale: scale,
                  child: Text(it.emoji, style: const TextStyle(fontSize: 36)),
                ),
              ),
              if (pop != null)
                Positioned(
                  top: -10 - pop * 30,
                  child: Text(
                    it.trash ? '+1' : '¡Ay!',
                    style: TextStyle(
                      fontFamily: 'Quicksand',
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      color: it.trash ? AppColors.greenDeep : AppColors.red,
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

/// Río visto desde arriba: orillas con pasto y sauces, agua que fluye
/// hacia abajo y cambia de turbia a cristalina.
class _RiverPainter extends CustomPainter {
  _RiverPainter(this.clean, this.clock);

  final double clean;
  final double clock;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final grass = Color.lerp(
      const Color(0xFFB5B07A),
      const Color(0xFF7FCB86),
      clean,
    )!;
    canvas.drawRect(Offset.zero & size, Paint()..color = grass);

    final water = Color.lerp(
      const Color(0xFF8D9B6A),
      const Color(0xFF3FBDEB),
      clean,
    )!;
    final river = Path()..moveTo(w * 0.16, 0);
    for (var y = 0.0; y <= h; y += 20) {
      river.lineTo(w * 0.16 + math.sin(y / 70) * 8, y);
    }
    for (var y = h; y >= 0; y -= 20) {
      river.lineTo(w * 0.84 + math.sin(y / 70 + 1) * 8, y);
    }
    river.close();
    canvas.drawPath(river, Paint()..color = water);

    // Corriente: rayas que bajan.
    final ripple = Paint()
      ..color = Colors.white.withValues(alpha: 0.18 + clean * 0.3)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final offset = (clock * 90) % 80;
    for (var y = -80.0 + offset; y < h; y += 80) {
      for (var i = 0; i < 4; i++) {
        final x = w * (0.26 + i * 0.16);
        final yy = y + (i.isEven ? 0 : 36);
        canvas.drawLine(Offset(x, yy), Offset(x, yy + 22), ripple);
      }
    }

    // Manchas de contaminación que desaparecen al limpiar.
    if (clean < 0.9) {
      final oil = Paint()
        ..color = const Color(0xFF5C5A3A).withValues(alpha: 0.35 * (1 - clean));
      final rnd = math.Random(5);
      for (var i = 0; i < 6; i++) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(
              w * (0.25 + rnd.nextDouble() * 0.5),
              (rnd.nextDouble() * h + clock * 40) % h,
            ),
            width: 50,
            height: 22,
          ),
          oil,
        );
      }
    }

    // Sauces en las orillas.
    final crown = Paint()
      ..color = Color.lerp(
        const Color(0xFF8E9E5A),
        const Color(0xFF3F9A4D),
        clean,
      )!;
    final light = Paint()
      ..color = Color.lerp(
        const Color(0xFFA9B472),
        const Color(0xFF67BF68),
        clean,
      )!;
    for (var i = 0; i < 6; i++) {
      final y = h * (i / 5);
      for (final x in [w * 0.04, w * 0.96]) {
        canvas.drawCircle(Offset(x, y + (x < w / 2 ? 0 : 40)), 26, crown);
        canvas.drawCircle(
          Offset(x - 6, y - 6 + (x < w / 2 ? 0 : 40)),
          14,
          light,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_RiverPainter old) =>
      old.clean != clean || old.clock != clock;
}
