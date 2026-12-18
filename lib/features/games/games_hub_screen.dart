import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/illustrations/scene_painter.dart';
import '../../core/presentation/content_style.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/chunky_button.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/riova_header.dart';
import '../../data/models/game.dart';
import '../../data/models/place.dart';
import '../../viewmodels/content_view_model.dart';
import '../../viewmodels/explorer_view_model.dart';
import 'common/game_scaffold.dart';

/// Pantalla "Juegos": nivel en una línea, el juego de la misión del día
/// destacado y todos los minijuegos en tarjetas compactas que se tocan
/// completas.
class GamesHubScreen extends ConsumerWidget {
  const GamesHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final explorer = ref.watch(explorerStateProvider);
    final progress = explorer.progress;
    final games = ref.watch(catalogProvider).games;
    final open = explorer.unlockedGameCount;
    return CustomScrollView(
      slivers: [
        const RiovaSliverHeader(section: 'Juegos'),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          sliver: SliverList.list(
            children: [
              const EntranceFade(child: _LevelStrip()),
              const SizedBox(height: 14),
              const EntranceFade(index: 1, child: _FeaturedMission()),
              const SizedBox(height: 20),
              EntranceFade(
                index: 2,
                child: Row(
                  children: [
                    Icon(
                      Icons.sports_esports_rounded,
                      color: AppColors.teal,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('Todos los juegos', style: t.titleLarge),
                    ),
                    Pill(
                      label: '$open/${games.length}',
                      icon: Icons.lock_open_rounded,
                      dense: true,
                      color: AppColors.cyanSoft,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: 196,
            ),
            itemCount: games.length,
            itemBuilder: (context, i) => EntranceFade(
              index: (3 + i).clamp(0, 6),
              child: GameCard(
                game: games[i],
                completed: progress.completedGames.contains(games[i].id.name),
                stars: progress.bestStars[games[i].id.name] ?? 0,
                locked: !explorer.isGameUnlocked(games[i]),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Nivel y avance en una sola línea (el detalle está en Inicio y Perfil).
class _LevelStrip extends ConsumerWidget {
  const _LevelStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final level = ref.watch(explorerStateProvider.select((s) => s.level));
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.shield_rounded, size: 18, color: AppColors.blue),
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
          ProgressBar(value: level.fraction, height: 8),
        ],
      ),
    );
  }
}

/// Qué muestra la tarjeta destacada.
enum _Featured { mission, next, stars }

/// Tarjeta grande de arriba: la misión del día mientras está pendiente.
/// Cumplida, recomienda la siguiente aventura: un juego aún sin ganar o,
/// si ya ganó todos, el que tiene menos estrellas.
class _FeaturedMission extends ConsumerWidget {
  const _FeaturedMission();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final status = ref.watch(todayMissionProvider);
    final explorer = ref.watch(explorerStateProvider);
    final catalog = ref.watch(catalogProvider);
    final progress = explorer.progress;

    GameInfo? game;
    var kind = _Featured.mission;
    if (!status.done) {
      game = catalog.gameById(status.mission.game);
    } else {
      final open = catalog.games.where(explorer.isGameUnlocked).toList();
      final pending = open.where(
        (g) => !progress.completedGames.contains(g.id.name),
      );
      if (pending.isNotEmpty) {
        game = pending.first;
        kind = _Featured.next;
      } else {
        int starsOf(GameInfo g) => progress.bestStars[g.id.name] ?? 0;
        final improvable = open.where((g) => starsOf(g) < 3).toList()
          ..sort((a, b) => starsOf(a).compareTo(starsOf(b)));
        if (improvable.isNotEmpty) {
          game = improvable.first;
          kind = _Featured.stars;
        }
      }
    }
    if (game == null) {
      // Misión cumplida y todo con 3 estrellas: solo la felicitación.
      return status.done ? const _MissionDoneLine() : const SizedBox.shrink();
    }
    final g = game;
    final tone = g.tone == ChunkyTone.soft ? ChunkyTone.cyan : g.tone;
    final stars = progress.bestStars[g.id.name] ?? 0;

    void play() {
      // Jugar la misión desde aquí acepta el reto: así gana el bono.
      if (kind == _Featured.mission && !status.accepted) {
        ref.read(explorerProvider.notifier).acceptMission();
      }
      context.push(Routes.game(g.id));
    }

    final (tag, tagIcon) = switch (kind) {
      _Featured.mission => ('Misión de hoy', Icons.flag_rounded),
      _Featured.next => ('Siguiente aventura', Icons.explore_rounded),
      _Featured.stars => ('¡Consigue más estrellas!', Icons.star_rounded),
    };
    final reward = switch (kind) {
      _Featured.mission => '+${status.mission.reward} extra',
      _Featured.next => '+${g.reward}',
      _Featured.stars => null,
    };
    final description = switch (kind) {
      _Featured.mission => status.mission.description,
      _Featured.next => g.description,
      _Featured.stars => 'Para ⭐⭐⭐: ${starsHintFor(g.id)}',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (status.done) ...[
          const _MissionDoneLine(),
          const SizedBox(height: 10),
        ],
        Pressable(
          onTap: play,
          semanticLabel: '$tag: ${g.title}. $description',
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1A0B3B66),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 110,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      SceneIllustration(spec: g.scene),
                      Positioned(
                        left: 12,
                        top: 12,
                        child: Pill(
                          label: tag,
                          icon: tagIcon,
                          color: AppColors.surface,
                          foreground: AppColors.teal,
                          uppercase: true,
                          dense: true,
                        ),
                      ),
                      if (reward != null)
                        Positioned(
                          right: 12,
                          top: 12,
                          child: Pill(
                            label: reward,
                            icon: Icons.water_drop_rounded,
                            color: AppColors.cyan,
                            foreground: Colors.white,
                            dense: true,
                          ),
                        ),
                      Center(child: _GameIcon(game: g, size: 56)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(g.title, style: t.titleLarge)),
                          if (kind == _Featured.stars) StarRow(stars: stars),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        description,
                        style: t.bodyMedium?.copyWith(color: AppColors.inkSoft),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 12),
                      ChunkyButton(
                        label: kind == _Featured.stars
                            ? '¡Intentarlo!'
                            : '¡Jugar ahora!',
                        tone: tone,
                        leading: Icons.play_arrow_rounded,
                        height: 50,
                        onPressed: play,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// "Misión de hoy cumplida": una línea, sin ocupar la tarjeta grande.
class _MissionDoneLine extends StatelessWidget {
  const _MissionDoneLine();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final green = AppColors.dark ? AppColors.green : AppColors.greenDeep;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.mintSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_rounded, color: green, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Misión de hoy cumplida · ¡Mañana hay otra!',
              style: t.titleSmall?.copyWith(color: green),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta compacta de un minijuego: se toca completa para jugar.
class GameCard extends StatelessWidget {
  const GameCard({
    super.key,
    required this.game,
    required this.completed,
    this.stars = 0,
    this.locked = false,
  });

  final GameInfo game;
  final bool completed;

  /// Mejores estrellas (0 si aún no lo gana o se ganó antes de que
  /// existieran las estrellas).
  final int stars;

  /// Minijuego extra aún no desbloqueado (por nivel o escaneando tótems).
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Pressable(
      semanticLabel: locked
          ? '${game.title}, bloqueado. ${game.unlock.label}.'
          : completed
          ? '${game.title}, $stars de 3 estrellas. Jugar.'
          : '${game.title}. Jugar.',
      onTap: () {
        if (locked) {
          // Al tocar uno bloqueado se explica cómo abrirlo.
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text('🔒 ${game.unlock.label}.')));
          return;
        }
        context.push(Routes.game(game.id));
      },
      child: Container(
        decoration: BoxDecoration(
          color: game.cardBackground,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: Color(0x140B3B66),
              blurRadius: 12,
              offset: Offset(0, 5),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 96,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  SceneIllustration(spec: game.scene),
                  if (locked) const ColoredBox(color: Color(0x990B2236)),
                  Center(
                    child: locked
                        ? const _LockBadge()
                        : _GameIcon(game: game, size: 46),
                  ),
                  if (!locked)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Pill(
                        label: '+${game.reward}',
                        icon: Icons.water_drop_rounded,
                        color: AppColors.cyan,
                        foreground: Colors.white,
                        dense: true,
                      ),
                    ),
                  if (!locked && !completed && game.isNew)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Pill(
                        label: '¡Nuevo!',
                        icon: Icons.auto_awesome_rounded,
                        color: AppColors.yellow,
                        foreground: AppColors.amberInk,
                        dense: true,
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      game.title,
                      style: t.titleMedium?.copyWith(height: 1.15),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    if (locked)
                      _Footer(
                        icon: Icons.lock_rounded,
                        text: _unlockShort(game.unlock),
                        color: AppColors.inkSoft,
                      )
                    else if (completed)
                      _Stars(stars: stars)
                    else
                      _Footer(
                        icon: Icons.play_circle_fill_rounded,
                        text: game.difficulty,
                        color: game.easy
                            ? (AppColors.dark
                                  ? AppColors.green
                                  : AppColors.greenDeep)
                            : AppColors.blue,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Condición más corta para la tarjeta: "Nivel 3", "Tótem del Centro"…
  /// (el texto completo sale al tocarla).
  static String _unlockShort(UnlockRule u) {
    if (u.level != null) return 'Nivel ${u.level}';
    if (u.scans != null) return '${u.scans} tótems';
    if (u.zone != null) {
      return u.zone == Zone.centro
          ? 'Tótem del Centro'
          : 'Tótem ${u.zone!.label}';
    }
    return 'Bloqueado';
  }
}

class _GameIcon extends StatelessWidget {
  const _GameIcon({required this.game, required this.size});

  final GameInfo game;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Color(0x260B2236), blurRadius: 8)],
      ),
      child: Icon(
        game.icon,
        size: size * 0.52,
        color: game.tone == ChunkyTone.soft ? AppColors.teal : game.tone.face,
      ),
    );
  }
}

class _LockBadge extends StatelessWidget {
  const _LockBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.lock_rounded, color: AppColors.inkSoft),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: color, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

/// Mejores estrellas de un juego ganado. Si se ganó antes de que existieran
/// las estrellas (0), se muestra solo "Completado".
class _Stars extends StatelessWidget {
  const _Stars({required this.stars});

  final int stars;

  @override
  Widget build(BuildContext context) {
    if (stars == 0) {
      return _Footer(
        icon: Icons.check_circle_rounded,
        text: 'Completado',
        color: AppColors.dark ? AppColors.green : AppColors.greenDeep,
      );
    }
    return Row(
      children: [
        for (var i = 0; i < 3; i++)
          Icon(
            i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
            size: 24,
            color: i < stars ? AppColors.yellow : AppColors.inkMuted,
          ),
      ],
    );
  }
}
