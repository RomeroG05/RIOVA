import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/illustrations/scene_painter.dart';
import '../../../core/mascot/rio_mascot.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/motion_widgets.dart';
import '../../../core/widgets/pressable.dart';
import '../../../data/models/game.dart';
import '../common/game_scaffold.dart';
import '../../../viewmodels/content_view_model.dart';
import '../../../viewmodels/games/detective_view_model.dart';
import '../../../viewmodels/games/game_session.dart';
import '../../../data/models/game_decks.dart';
import '../../../core/presentation/content_style.dart';

/// Minijuego "Detective de Inundaciones".
class FloodDetectiveGame extends ConsumerStatefulWidget {
  const FloodDetectiveGame({super.key});

  @override
  ConsumerState<FloodDetectiveGame> createState() => _FloodDetectiveGameState();
}

class _FloodDetectiveGameState extends ConsumerState<FloodDetectiveGame> {
  late final game = ref.read(catalogProvider).gameById(GameId.detective)!;
  late final DetectiveViewModel _vm = ref.read(detectiveProvider.notifier);
  final _panelKey = GlobalKey();

  void _selectSpot(int i) {
    if (!_vm.selectSpot(i)) return;
    final ctx = _panelKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: AppMotion.of(context, AppMotion.slow),
        curve: AppMotion.easeInOut,
      );
    }
  }

  void _feedback(bool? right) {
    if (right == null) return;
    right ? HapticFeedback.mediumImpact() : HapticFeedback.heavyImpact();
  }

  void _useLupa() {
    if (_vm.useLupa()) HapticFeedback.selectionClick();
  }

  Future<void> _finish(GameResult r) async {
    final again = await finishGame(
      context,
      ref,
      game: game,
      won: r.won,
      score: r.score,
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
    ref.listen(detectiveProvider.select((s) => s.result), (prev, r) {
      if (r != null && prev == null) _finish(r);
    });
    final s = ref.watch(detectiveProvider);
    if (s.phase == DetectivePhase.intro) {
      return GameScaffold(
        game: game,
        body: GameIntro(
          game: game,
          accessory: MascotAccessory.magnifier,
          onStart: _vm.start,
          instructions: const [
            'El río Malacatos se desbordó. Investiga las 5 zonas críticas de la escena.',
            'En cada pista responde la pregunta y elige la herramienta de mitigación correcta.',
            'Cada error cuesta una vida. Usa la Super Lupa para descartar una respuesta.',
          ],
        ),
      );
    }

    final t = Theme.of(context).textTheme;
    final resolved = s.resolved;
    final waterLevel = s.waterLevel;

    return GameScaffold(
      game: game,
      inProgress: s.playing,
      onPauseChanged: _vm.setPaused,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Shake(
            trigger: s.mistakes,
            child: GameHud(
              paused: s.paused,
              onPause: _vm.togglePause,
              seconds: s.seconds,
              lives: s.lives,
              progress: '${s.solved.length}/${s.clues.length} Pistas',
            ),
          ),
          const SizedBox(height: 10),
          AppCard(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.water_drop_outlined,
                      color: AppColors.teal,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Caso Malacatos: Nivel de Control',
                        style: t.titleSmall,
                      ),
                    ),
                    Text(
                      '${(resolved * 100).round()}% Resuelto',
                      style: t.labelMedium?.copyWith(color: AppColors.teal),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ProgressBar(
                  value: resolved,
                  colors: [AppColors.teal, AppColors.cyan, AppColors.green],
                  showKnob: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const RioSays(
            tag: 'MISIÓN FLUVIAL',
            accessory: MascotAccessory.magnifier,
            message: '¡Alerta en el cauce! Investiga las 5 zonas críticas en el río Malacatos para descubrir por qué subió el nivel del agua.',
          ),
          const SizedBox(height: 12),
          _Scene(
            clues: s.clues,
            solved: s.solved,
            current: s.current,
            waterLevel: waterLevel,
            onSelect: _selectSpot,
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            key: _panelKey,
            duration: AppMotion.of(context, AppMotion.medium),
            switchInCurve: AppMotion.easeOut,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0.06, 0),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
            ),
            child: _CluePanel(
              key: ValueKey(s.current),
              index: s.current,
              clue: s.clue,
              eliminated: s.eliminated,
              wrongOption: s.wrongOption,
              answered: s.answered,
              lupas: s.lupas,
              onAnswer: (i) => _feedback(_vm.answer(i)),
              onLupa: _useLupa,
            ),
          ),
          const SizedBox(height: 16),
          AnimatedOpacity(
            duration: AppMotion.of(context, AppMotion.medium),
            opacity: s.answered ? 1 : 0.45,
            child: IgnorePointer(
              ignoring: !s.answered,
              child: _ToolsPanel(
                solved: s.solved.contains(s.current),
                correct: s.clue.tool,
                wrong: s.wrongTool,
                onPick: (tool) => _feedback(_vm.pickTool(tool)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Scene extends StatelessWidget {
  const _Scene({
    required this.clues,
    required this.solved,
    required this.current,
    required this.waterLevel,
    required this.onSelect,
  });

  final List<DetectiveClue> clues;
  final Set<int> solved;
  final int current;
  final double waterLevel;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.blueSoft,
        borderRadius: BorderRadius.circular(26),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            child: Row(
              children: [
                Icon(Icons.near_me_outlined, color: AppColors.teal, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Sector Puente Bolívar, Río Malacatos',
                    style: t.titleSmall,
                  ),
                ),
                Pill(
                  label: 'Pista ${current + 1} Activa',
                  dense: true,
                  color: AppColors.cyanSoft,
                ),
              ],
            ),
          ),
          AspectRatio(
            aspectRatio: 1.25,
            child: LayoutBuilder(
              builder: (context, c) {
                return Stack(
                  children: [
                    Positioned.fill(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(end: waterLevel),
                        duration: AppMotion.of(
                          context,
                          const Duration(milliseconds: 900),
                        ),
                        curve: AppMotion.easeInOut,
                        builder: (context, level, _) => SceneIllustration(
                          spec: SceneSpec.storm.copyWith(
                            waterLevel: level,
                            rain: level > 0.25,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3D6),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFE2B866),
                              width: 2,
                            ),
                          ),
                          child: Text(
                            'DETECTIVE DE\nINUNDACIONES',
                            textAlign: TextAlign.center,
                            style: t.labelSmall?.copyWith(
                              color: const Color(0xFF6B4A1D),
                              fontSize: 12,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ),
                    ),
                    for (final (i, clue) in clues.indexed)
                      Positioned(
                        left: clue.x * c.maxWidth - 60,
                        top: clue.y * c.maxHeight - 24,
                        width: 120,
                        child: _Hotspot(
                          label: clue.spot,
                          solved: solved.contains(i),
                          active: i == current && !solved.contains(i),
                          onTap: () => onSelect(i),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Hotspot extends StatelessWidget {
  const _Hotspot({
    required this.label,
    required this.solved,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool solved;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final (bg, icon, fg) = solved
        ? (AppColors.green, Icons.check_circle_outline_rounded, Colors.white)
        : active
        ? (AppColors.cyan, Icons.search_rounded, Colors.white)
        : (AppColors.surface, Icons.help_outline_rounded, AppColors.blue);
    return Pressable(
      onTap: onTap,
      semanticLabel: '$label${solved ? ', resuelto' : ''}',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PulseRing(
            active: active,
            size: 46,
            child: AnimatedContainer(
              duration: AppMotion.of(context, AppMotion.medium),
              curve: AppMotion.easeOut,
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: bg,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x330B2236),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(icon, color: fg, size: 24),
            ),
          ),
          const SizedBox(height: 3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              active ? '¡Investigar aquí!' : label,
              style: t.labelMedium?.copyWith(
                color: AppColors.ink,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CluePanel extends StatelessWidget {
  const _CluePanel({
    super.key,
    required this.index,
    required this.clue,
    required this.eliminated,
    required this.wrongOption,
    required this.answered,
    required this.lupas,
    required this.onAnswer,
    required this.onLupa,
  });

  final int index;
  final DetectiveClue clue;
  final Set<int> eliminated;
  final int? wrongOption;
  final bool answered;
  final int lupas;
  final ValueChanged<int> onAnswer;
  final VoidCallback onLupa;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(top: 10, right: 8),
                decoration: const BoxDecoration(
                  color: AppColors.cyan,
                  shape: BoxShape.circle,
                ),
              ),
              Expanded(
                child: Text(
                  'Pista #${index + 1}: ${clue.title}',
                  style: t.titleLarge,
                ),
              ),
              Pill(label: clue.tag, dense: true, color: AppColors.cyanSoft),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceTint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const IconBubble(icon: Icons.landscape_outlined, size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    clue.question,
                    style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (final (i, o) in clue.options.indexed) ...[
            _Option(
              letter: String.fromCharCode(65 + i),
              text: o,
              correct: answered && i == clue.answer,
              wrong: wrongOption == i,
              eliminated: eliminated.contains(i) && wrongOption != i,
              praise: answered && i == clue.answer ? clue.praise : null,
              onTap: () => onAnswer(i),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 4),
          Opacity(
            opacity: lupas > 0 && !answered ? 1 : 0.5,
            child: Pressable(
              onTap: lupas > 0 && !answered ? onLupa : null,
              semanticLabel: 'Usar Super Lupa, $lupas disponibles',
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.cyan, AppColors.blue],
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.manage_search_rounded,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '¡Poder de Río: Super Lupa Rayos X!',
                        style: t.titleSmall?.copyWith(color: Colors.white),
                      ),
                    ),
                    Pill(
                      label: '$lupas Disponibles',
                      color: const Color(0x33FFFFFF),
                      foreground: Colors.white,
                      dense: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.letter,
    required this.text,
    required this.correct,
    required this.wrong,
    required this.eliminated,
    required this.praise,
    required this.onTap,
  });

  final String letter;
  final String text;
  final bool correct;
  final bool wrong;
  final bool eliminated;
  final String? praise;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final bg = correct
        ? AppColors.mint
        : wrong
        ? AppColors.redSoft
        : AppColors.surface;
    return AnimatedOpacity(
      duration: AppMotion.of(context, AppMotion.medium),
      opacity: eliminated ? 0.35 : 1,
      child: Pressable(
        onTap: onTap,
        semanticLabel: 'Opción $letter',
        child: AnimatedContainer(
          duration: AppMotion.of(context, AppMotion.fast),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: correct
                  ? AppColors.greenDark
                  : wrong
                  ? AppColors.red
                  : AppColors.outline,
              width: 1.5,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: correct
                      ? AppColors.greenDeep
                      : wrong
                      ? AppColors.red
                      : AppColors.surfaceBlue,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: correct || wrong
                    ? Icon(
                        correct ? Icons.check_rounded : Icons.close_rounded,
                        color: Colors.white,
                        size: 17,
                      )
                    : Text(
                        letter,
                        style: t.labelMedium?.copyWith(color: AppColors.teal),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      text,
                      style: t.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration: eliminated
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    if (praise != null)
                      EntranceFade(
                        child: Text(
                          praise!,
                          style: t.labelMedium?.copyWith(
                            color: AppColors.greenDeep,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolsPanel extends StatelessWidget {
  const _ToolsPanel({
    required this.solved,
    required this.correct,
    required this.wrong,
    required this.onPick,
  });

  final bool solved;
  final ClueTool correct;
  final ClueTool? wrong;
  final ValueChanged<ClueTool> onPick;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.construction_rounded, color: AppColors.greenDeep),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Herramientas de Mitigación Fluvial',
                  style: t.titleMedium,
                ),
              ),
              Pill(
                label: 'Elige una',
                color: AppColors.mintSoft,
                foreground: AppColors.greenDeep,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Selecciona la acción ecológica correcta para salvar esta curva del río Malacatos:',
            style: t.bodyMedium,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final tool in ClueTool.values) ...[
                Expanded(
                  child: Pressable(
                    onTap: () => onPick(tool),
                    semanticLabel: tool.label,
                    child: AnimatedContainer(
                      duration: AppMotion.of(context, AppMotion.fast),
                      height: 118,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: solved && tool == correct
                            ? AppColors.mintSoft
                            : wrong == tool
                            ? AppColors.redSoft
                            : AppColors.surfaceTint,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: solved && tool == correct
                              ? AppColors.green
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconBubble(
                            icon: solved && tool == correct
                                ? Icons.check_rounded
                                : tool.icon,
                            color: solved && tool == correct
                                ? AppColors.green
                                : AppColors.blueSoft,
                            foreground: solved && tool == correct
                                ? Colors.white
                                : AppColors.teal,
                            size: 46,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            tool.label,
                            textAlign: TextAlign.center,
                            style: t.labelMedium?.copyWith(
                              color: AppColors.ink,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (tool != ClueTool.values.last) const SizedBox(width: 8),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
