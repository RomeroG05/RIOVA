import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/illustrations/scene_painter.dart';
import '../../core/mascot/rio_mascot.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/chunky_button.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/riova_header.dart';
import '../../core/widgets/two_column_grid.dart';
import '../../data/models/level.dart';
import '../../viewmodels/explorer_view_model.dart';

/// Pantalla "Inicio": saludo con nivel y racha, misión del día y accesos
/// rápidos. Pensada para verse completa sin desplazarse.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(explorerStateProvider);
    final name = state.profile?.name ?? 'Explorador';
    final content = state.content;
    final progress = state.progress;
    final places = content.places.length;
    final visited = progress.visited.length;
    final games = content.games.length;
    final played = progress.completedGames.length;
    final medals = content.medals.length;
    final won = state.unlockedMedals;
    final stories = content.stories.length;
    String count(int n, String one, String many) => '$n ${n == 1 ? one : many}';

    final shortcuts = [
      (
        Icons.explore_rounded,
        AppColors.cyanSoft,
        AppColors.teal,
        'Mapa',
        Routes.map,
        '$visited de $places lugares',
        places == 0 ? null : visited / places,
      ),
      (
        Icons.sports_esports_rounded,
        AppColors.blueSoft,
        AppColors.blue,
        'Juegos',
        Routes.games,
        '$played de $games jugados',
        games == 0 ? null : played / games,
      ),
      (
        Icons.menu_book_rounded,
        AppColors.mintSoft,
        AppColors.greenDeep,
        'Biblioteca',
        Routes.library,
        count(stories, 'historia', 'historias'),
        null,
      ),
      (
        Icons.military_tech_rounded,
        AppColors.yellowSoft,
        AppColors.amberInk,
        'Logros',
        Routes.profile,
        '$won de $medals medallas',
        medals == 0 ? null : won / medals,
      ),
    ];

    return CustomScrollView(
      slivers: [
        const RiovaSliverHeader(section: 'Inicio'),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          sliver: SliverList.list(
            children: [
              EntranceFade(
                child: _Hero(
                  name: name,
                  level: state.level,
                  streak: state.streak,
                ),
              ),
              const SizedBox(height: 14),
              const EntranceFade(index: 1, child: _MissionCard()),
              const SizedBox(height: 14),
              TwoColumnGrid(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final (i, s) in shortcuts.indexed)
                    EntranceFade(
                      index: 2 + i,
                      child: _Shortcut(
                        icon: s.$1,
                        color: s.$2,
                        foreground: s.$3,
                        title: s.$4,
                        subtitle: s.$6,
                        fraction: s.$7,
                        onTap: () => s.$5 == Routes.library
                            ? context.push(s.$5)
                            : context.go(s.$5),
                      ),
                    ),
                ],
              ),
              if (content.welcomeFacts.isNotEmpty) ...[
                const SizedBox(height: 14),
                EntranceFade(
                  index: 6,
                  child: _DailyFact(
                    // Un dato distinto cada día, el mismo durante todo el día.
                    fact:
                        content.welcomeFacts[_dayOfYear() %
                            content.welcomeFacts.length],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  static int _dayOfYear() {
    final now = DateTime.now();
    return now.difference(DateTime(now.year)).inDays;
  }
}

/// Saludo, racha de días y nivel en una sola tarjeta. Al tocarla se abre
/// el perfil (logros y detalle del nivel).
class _Hero extends StatelessWidget {
  const _Hero({required this.name, required this.level, required this.streak});

  final String name;
  final LevelProgress level;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Pressable(
      onTap: () => context.go(Routes.profile),
      semanticLabel:
          'Hola, $name. Nivel ${level.level}: ${level.current.title}. '
          '${streak > 0 ? 'Racha de $streak días.' : ''}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: DecoratedBox(
          decoration: BoxDecoration(color: AppColors.surface),
          child: Stack(
            children: [
              // Paisaje de Loja muy suave detrás del saludo.
              const Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 96,
                child: Opacity(
                  opacity: 0.35,
                  child: SceneIllustration(spec: SceneSpec.valley),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.surface.withValues(alpha: 0),
                        AppColors.surface,
                      ],
                      stops: const [0.1, 0.6],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: AppColors.cyanSoft,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x1A0B3B66),
                                blurRadius: 10,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: const RioMascot(size: 44),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '¡Hola, $name! 👋',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: t.headlineSmall,
                              ),
                              const SizedBox(height: 6),
                              if (streak > 0)
                                Pill(
                                  label: streak == 1
                                      ? '🔥 1 día seguido'
                                      : '🔥 $streak días seguidos',
                                  color: const Color(0xFFFFE9D6),
                                  foreground: const Color(0xFFB4470F),
                                  dense: true,
                                )
                              else
                                Text(
                                  '¿Listo para cuidar el río?',
                                  style: t.bodyMedium,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Icon(
                          Icons.shield_rounded,
                          size: 18,
                          color: AppColors.blue,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Nivel ${level.level} · ${level.current.title}',
                            style: t.titleSmall,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(
                          Icons.water_drop_rounded,
                          size: 16,
                          color: AppColors.cyanDark,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          level.isMax
                              ? '${level.gotitas}'
                              : '${level.gotitas} / ${level.next!.threshold}',
                          style: t.labelMedium?.copyWith(
                            color: AppColors.teal,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ProgressBar(value: level.fraction),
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

/// Acceso rápido grande y colorido con el avance del niño en esa sección.
class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.icon,
    required this.color,
    required this.foreground,
    required this.title,
    required this.subtitle,
    required this.fraction,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final Color foreground;
  final String title;
  final String subtitle;

  /// Avance 0–1; `null` si la sección no tiene meta (Biblioteca).
  final double? fraction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Pressable(
      onTap: onTap,
      semanticLabel: '$title: $subtitle',
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: foreground.withValues(alpha: 0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: foreground, size: 26),
                ),
                const Spacer(),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: foreground.withValues(alpha: 0.6),
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: t.titleMedium?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w800,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: t.bodySmall?.copyWith(
                color: foreground.withValues(alpha: 0.85),
              ),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            // La Biblioteca no tiene meta: se reserva el alto para que las
            // cuatro tarjetas midan lo mismo.
            // Barra simple (sin LayoutBuilder): la cuadrícula mide el alto
            // intrínseco de cada fila y ProgressBar no lo admite.
            Container(
              height: 6,
              decoration: BoxDecoration(
                color: fraction == null
                    ? Colors.transparent
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(3),
              ),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: (fraction ?? 0).clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: foreground,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Dato del día": un dato curioso que cambia cada día.
class _DailyFact extends StatelessWidget {
  const _DailyFact({required this.fact});

  final String fact;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.yellowSoft,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Text('💡', style: TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DATO DEL DÍA',
                  style: t.labelSmall?.copyWith(
                    color: AppColors.amberInk,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(fact, style: t.bodyMedium?.copyWith(height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MissionCard extends ConsumerWidget {
  const _MissionCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final status = ref.watch(todayMissionProvider);
    final mission = status.mission;
    final accepted = status.accepted;
    final done = status.done;

    final (label, tone, icon) = done
        ? ('¡Misión completada!', ChunkyTone.green, Icons.verified_rounded)
        : accepted
        ? ('Ir a la misión', ChunkyTone.cyan, Icons.play_arrow_rounded)
        : ('Aceptar reto', ChunkyTone.green, Icons.check_circle_rounded);

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'MISIÓN DEL DÍA',
                  style: t.labelSmall?.copyWith(
                    color: AppColors.greenDeep,
                    fontSize: 12,
                  ),
                ),
              ),
              Pill(
                label: '+${mission.reward} Gotas',
                icon: Icons.water_drop_rounded,
                color: AppColors.cyanSoft,
                foreground: AppColors.ink,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.surfaceBlue,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  mission.emoji,
                  style: const TextStyle(fontSize: 24),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(mission.title, style: t.titleLarge),
                    Text(mission.description, style: t.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: AppMotion.of(context, AppMotion.medium),
            switchInCurve: AppMotion.easeOut,
            child: ChunkyButton(
              key: ValueKey(label),
              label: label,
              tone: tone,
              leading: icon,
              height: 52,
              onPressed: done
                  ? null
                  : () {
                      if (!accepted) {
                        ref.read(explorerProvider.notifier).acceptMission();
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                '¡Reto aceptado! Completa “${status.gameTitle}” hoy.',
                              ),
                            ),
                          );
                      } else {
                        context.push(Routes.game(mission.game));
                      }
                    },
            ),
          ),
        ],
      ),
    );
  }
}
