import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/mascot/rio_mascot.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/chunky_button.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../core/widgets/pressable.dart';
import '../../../data/models/game.dart';
import '../common/game_scaffold.dart';
import '../../../core/widgets/two_column_grid.dart';
import '../../../viewmodels/content_view_model.dart';
import '../../../viewmodels/games/quiz_view_model.dart';
import '../../../viewmodels/games/game_session.dart';

/// Minijuego "¿Cuánto sabes de Loja?".
class LojaQuizGame extends ConsumerStatefulWidget {
  const LojaQuizGame({super.key});

  @override
  ConsumerState<LojaQuizGame> createState() => _LojaQuizGameState();
}

class _LojaQuizGameState extends ConsumerState<LojaQuizGame>
    with SingleTickerProviderStateMixin {
  late final game = ref.read(catalogProvider).gameById(GameId.quiz)!;
  late final QuizViewModel _vm = ref.read(quizProvider.notifier);

  /// Anillo de cuenta regresiva (solo visual: el tiempo lo controla el VM).
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: QuizViewModel.perQuestion,
  );

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _onChange(QuizState? prev, QuizState next) {
    if (next.results.length > (prev?.results.length ?? 0)) {
      next.results.last
          ? HapticFeedback.mediumImpact()
          : HapticFeedback.heavyImpact();
    }
    if (next.answered) {
      _clock.stop();
    } else if (next.started &&
        (prev?.started != true || prev?.index != next.index)) {
      _clock.forward(from: 0);
    }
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
      _vm.start();
    } else {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(quizProvider, _onChange);
    final s = ref.watch(quizProvider);
    const count = QuizViewModel.count;
    if (!s.started) {
      return GameScaffold(
        game: game,
        body: GameIntro(
          game: game,
          onStart: _vm.start,
          instructions: [
            'Responde $count preguntas sobre Loja y sus ríos.',
            'Tienes ${QuizViewModel.perQuestion.inSeconds} segundos por pregunta.',
            'Acierta al menos ${QuizViewModel.toWin} para ganar tus gotitas.',
          ],
        ),
      );
    }
    final q = s.question;
    final t = Theme.of(context).textTheme;
    const bubbleColors = [
      Color(0xFF7CD3F7),
      Color(0xFF9BE3A8),
      Color(0xFFFFD27A),
      Color(0xFFC8B6FF),
    ];
    return GameScaffold(
      game: game,
      inProgress: true,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          // Sin barra superior: el número de pregunta y los puntos de
          // colores (verde acierto, rojo error) bastan.
          Text(
            'Pregunta ${s.index + 1} de $count',
            textAlign: TextAlign.center,
            style: t.titleSmall?.copyWith(color: AppColors.inkSoft),
          ),
          const SizedBox(height: 8),
          // Progreso con puntos de colores.
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < count; i++)
                AnimatedContainer(
                  duration: AppMotion.of(context, AppMotion.medium),
                  curve: AppMotion.easeOut,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == s.index ? 22 : 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: i < s.results.length
                        ? (s.results[i] ? AppColors.green : AppColors.red)
                        : i == s.index
                        ? AppColors.cyan
                        : AppColors.outline,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              RioMascot(
                size: 64,
                mood: s.picked == null
                    ? MascotMood.thinking
                    : s.picked == q.answer
                    ? MascotMood.cheer
                    : MascotMood.sad,
              ),
              const Spacer(),
              SizedBox(
                width: 64,
                height: 64,
                child: AnimatedBuilder(
                  animation: _clock,
                  builder: (context, _) {
                    final left =
                        (QuizViewModel.perQuestion.inSeconds *
                                (1 - _clock.value))
                            .ceil();
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox.expand(
                          child: CircularProgressIndicator(
                            value: 1 - _clock.value,
                            strokeWidth: 6,
                            backgroundColor: AppColors.blueSoft,
                            color: left <= 5 ? AppColors.red : AppColors.cyan,
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        Text(
                          '$left',
                          style: t.titleLarge?.copyWith(
                            color: left <= 5 ? AppColors.red : AppColors.teal,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: AppMotion.of(context, AppMotion.medium),
            switchInCurve: AppMotion.easeOut,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0.08, 0),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
            ),
            child: Column(
              key: ValueKey(s.index),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  ledgeColor: AppColors.cyanSoft,
                  child: Text(
                    q.question,
                    style: t.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 16),
                Shake(
                  trigger: s.mistakes,
                  child: TwoColumnGrid(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final (i, o) in q.options.indexed)
                        _Bubble(
                          text: o,
                          color: bubbleColors[i % bubbleColors.length],
                          state: s.picked == null
                              ? null
                              : i == q.answer
                              ? true
                              : i == s.picked
                              ? false
                              : null,
                          dimmed:
                              s.picked != null &&
                              i != q.answer &&
                              i != s.picked,
                          onTap: () => _vm.choose(i),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (s.timedOut)
            EntranceFade(
              child: Text(
                '¡Se acabó el tiempo! ⏰',
                textAlign: TextAlign.center,
                style: t.titleSmall?.copyWith(color: AppColors.red),
              ),
            ),
          // Explicación: la gotita cuenta por qué, acierte o no, y el niño
          // pasa a la siguiente cuando termina de leer.
          if (s.answered && q.explanation.isNotEmpty) ...[
            const SizedBox(height: 4),
            EntranceFade(
              child: RioSays(
                label: s.picked == q.answer ? '¡Correcto!' : '¡Aprendamos!',
                mood: s.picked == q.answer
                    ? MascotMood.cheer
                    : MascotMood.thinking,
                message: q.explanation,
              ),
            ),
            const SizedBox(height: 14),
            ChunkyButton(
              label: s.index + 1 < count ? 'Siguiente' : 'Ver resultado',
              tone: ChunkyTone.cyan,
              trailing: Icons.arrow_forward_rounded,
              height: 54,
              onPressed: _vm.next,
            ),
            const SizedBox(height: 12),
          ],
          Text(
            'Aciertos: ${s.score}',
            textAlign: TextAlign.center,
            style: t.titleMedium?.copyWith(color: AppColors.teal),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.text,
    required this.color,
    required this.state,
    required this.dimmed,
    required this.onTap,
  });

  final String text;
  final Color color;

  /// `true` correcta, `false` elegida incorrecta, `null` neutra.
  final bool? state;
  final bool dimmed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final bg = state == true
        ? AppColors.green
        : state == false
        ? AppColors.red
        : color;
    final fg = state == null ? AppColors.ink : Colors.white;
    return AnimatedOpacity(
      duration: AppMotion.of(context, AppMotion.fast),
      opacity: dimmed ? 0.4 : 1,
      child: Pressable(
        onTap: onTap,
        semanticLabel: text,
        child: AnimatedContainer(
          duration: AppMotion.of(context, AppMotion.fast),
          curve: AppMotion.easeOut,
          constraints: const BoxConstraints(minHeight: 112),
          padding: const EdgeInsets.fromLTRB(12, 18, 12, 18),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: bg.withValues(alpha: 0.45),
                blurRadius: 0,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                left: 6,
                top: 4,
                child: Container(
                  width: 14,
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              Center(
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: t.titleSmall?.copyWith(color: fg),
                ),
              ),
              if (state != null)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Icon(
                    state! ? Icons.check_circle_rounded : Icons.cancel_rounded,
                    color: Colors.white,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
