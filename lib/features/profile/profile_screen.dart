import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/riova_header.dart';
import '../../data/models/app_content.dart';
import '../../data/models/explorer.dart';
import '../../data/models/place.dart';
import '../../viewmodels/explorer_view_model.dart';
import '../onboarding/create_explorer_screen.dart';
import '../../core/widgets/two_column_grid.dart';
import '../../core/widgets/hat.dart';
import '../../core/widgets/profile_banner.dart';
import '../../core/presentation/content_style.dart';
import '../../viewmodels/content_view_model.dart';
import '../../data/models/medal.dart';

/// Pantalla "Mi perfil".
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(explorerStateProvider);
    final unlocked = s.unlockedMedals;
    final content = ref.watch(catalogProvider);
    final medals = content.medals;

    final progress = s.progress;
    final stars = progress.bestStars.values.fold(0, (a, b) => a + b);
    // Conseguidas primero: lo logrado se ve sin bajar.
    final sortedMedals = [
      ...medals.where(s.medalUnlocked),
      ...medals.where((m) => !s.medalUnlocked(m)),
    ];

    final children = <Widget>[
      _IdentityCard(state: s),
      _StreakCard(state: s),
      Row(
        children: [
          Expanded(
            child: _Stat(
              icon: Icons.star_rounded,
              color: AppColors.yellowSoft,
              foreground: AppColors.amberInk,
              value: stars,
              total: content.games.length * 3,
              label: 'Estrellas',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _Stat(
              icon: Icons.explore_rounded,
              color: AppColors.cyanSoft,
              foreground: AppColors.teal,
              value: progress.visited.length,
              total: content.places.length,
              label: 'Lugares',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _Stat(
              icon: Icons.military_tech_rounded,
              color: AppColors.mintSoft,
              foreground: AppColors.greenDeep,
              value: unlocked,
              total: medals.length,
              label: 'Medallas',
            ),
          ),
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            title: '¡Mis medallas! 🎖️',
            trailing: Pill(
              label: '$unlocked de ${medals.length}',
              dense: true,
              color: AppColors.cyanSoft,
            ),
            subtitle: 'Toca una para ver cómo se gana y su secreto.',
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, box) {
              const gap = 10.0;
              final w = (box.maxWidth - gap * 2) / 3;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final m in sortedMedals)
                    SizedBox(
                      width: w,
                      child: _MedalTile(
                        medal: m,
                        progress: s.medalProgress(m),
                        unlocked: s.medalUnlocked(m),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      _JourneyCard(progress: progress, content: content),
    ];

    return CustomScrollView(
      slivers: [
        const RiovaSliverHeader(section: 'Perfil'),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          sliver: SliverList.separated(
            itemCount: children.length,
            separatorBuilder: (_, _) => const SizedBox(height: 18),
            itemBuilder: (context, i) =>
                EntranceFade(index: i.clamp(0, 4), child: children[i]),
          ),
        ),
      ],
    );
  }
}

class _IdentityCard extends ConsumerWidget {
  const _IdentityCard({required this.state});

  final ExplorerState state;

  void _changeAvatar(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      // Con 8 animales la hoja puede pasar del alto por defecto (9/16).
      isScrollControlled: true,
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final current = ref.watch(
            explorerStateProvider.select((s) => s.profile?.avatar),
          );
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Elige tu guardián',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 14),
                TwoColumnGrid(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final a in ExplorerAvatar.values)
                      AvatarCard(
                        avatar: a,
                        selected: a == current,
                        onTap: () {
                          ref.read(explorerProvider.notifier).updateAvatar(a);
                          Future.delayed(const Duration(milliseconds: 250), () {
                            if (context.mounted) Navigator.pop(context);
                          });
                        },
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final level = state.level;
    final profile = state.profile;
    return ProfileBanner(
      bannerId: state.progress.equippedBanner,
      child: Column(
        children: [
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedSwitcher(
                    duration: AppMotion.of(context, AppMotion.medium),
                    transitionBuilder: (child, anim) => ScaleTransition(
                      scale: Tween(begin: 0.9, end: 1.0).animate(
                        CurvedAnimation(parent: anim, curve: AppMotion.playful),
                      ),
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: WithHat(
                      key: ValueKey((
                        profile?.avatar,
                        state.progress.equippedHat,
                      )),
                      hatId: state.progress.equippedHat,
                      size: 92,
                      child: Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE6F6FD),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 4),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          profile?.avatar.emoji ?? '💧',
                          style: const TextStyle(fontSize: 46),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: AppColors.green,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                      child: const Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile?.name ?? 'Explorador',
                      style: t.headlineMedium?.copyWith(color: Colors.white),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Pill(
                      label: 'Nivel ${level.level} · ${level.current.title}',
                      icon: Icons.shield_rounded,
                      color: AppColors.green,
                      foreground: AppColors.ink,
                      dense: true,
                    ),
                  ],
                ),
              ),
              // Ajustes: lo usan más los papás, por eso va discreto.
              _CardAction(
                icon: Icons.settings_rounded,
                label: 'Abrir ajustes',
                onTap: () => context.push(Routes.settings),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Avance del nivel: una sola vez, con las gotas.
          Row(
            children: [
              const Icon(
                Icons.water_drop_rounded,
                color: Colors.white,
                size: 16,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  level.isMax
                      ? '${level.gotitas} gotas · ¡Nivel máximo! 🏆'
                      : '${level.gotitas} / ${level.next!.threshold} gotas',
                  style: t.labelLarge?.copyWith(color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ProgressBar(
            value: level.fraction,
            height: 12,
            colors: [AppColors.cyan, AppColors.mint],
            track: const Color(0x55FFFFFF),
            showKnob: true,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _BigAction(
                  icon: Icons.storefront_rounded,
                  label: 'Tienda',
                  badge: '💧 ${state.progress.wallet}',
                  onTap: () => context.push(Routes.store),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BigAction(
                  icon: Icons.swap_horiz_rounded,
                  label: 'Cambiar avatar',
                  onTap: () => _changeAvatar(context, ref),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Botón grande y translúcido de la tarjeta del explorador.
class _BigAction extends StatelessWidget {
  const _BigAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String label;
  final String? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Pressable(
      semanticLabel: badge == null ? label : '$label, $badge',
      onTap: onTap,
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33062E5E),
              blurRadius: 0,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.blue, size: 20),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.labelLarge?.copyWith(
                  color: const Color(0xFF0B57B8),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F4FD),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      badge!,
                      style: t.labelSmall?.copyWith(
                        color: const Color(0xFF0B57B8),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StreakCard extends ConsumerWidget {
  const _StreakCard({required this.state});

  final ExplorerState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final streak = state.streak;
    final week = state.week;
    const labels = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

    return AppCard(
      ledgeColor: AppColors.blueSoft,
      child: Column(
        children: [
          Row(
            children: [
              IconBubble(
                icon: Icons.local_fire_department_rounded,
                color: AppColors.blueSoft,
                foreground: AppColors.blue,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$streak ${streak == 1 ? 'día seguido' : 'días seguidos'} 🔥',
                      style: t.titleLarge,
                    ),
                    Text(
                      '¡Cada día que aprendes, tu aventura crece!',
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
              Pill(
                label: 'Récord: ${state.progress.bestStreak} d',
                icon: Icons.emoji_events_outlined,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final (i, day) in week.indexed) ...[
                Expanded(
                  child: _DayPill(
                    label: day.isToday ? 'HOY' : labels[i],
                    active: day.active,
                    today: day.isToday,
                    future: day.isFuture,
                  ),
                ),
                if (i < 6) const SizedBox(width: 5),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill({
    required this.label,
    required this.active,
    required this.today,
    required this.future,
  });

  final String label;
  final bool active;
  final bool today;
  final bool future;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final bg = today
        ? AppColors.cyan
        : future
        ? AppColors.surfaceTint
        : AppColors.surface;
    return Semantics(
      label: '$label${active ? ', con actividad' : ''}',
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: today ? AppColors.cyan : AppColors.outline),
          boxShadow: today
              ? const [
                  BoxShadow(
                    color: Color(0x5512BDEA),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Text(
              label,
              style: t.labelSmall?.copyWith(
                color: today
                    ? Colors.white
                    : future
                    ? AppColors.inkMuted
                    : AppColors.ink,
                fontSize: label == 'HOY' ? 9.5 : 11,
                letterSpacing: 0,
              ),
            ),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: today
                    ? Colors.white
                    : active
                    ? AppColors.blueSoft
                    : AppColors.surfaceTint,
                shape: BoxShape.circle,
              ),
              child: Icon(
                future
                    ? Icons.lock_outline_rounded
                    : active
                    ? Icons.water_drop_rounded
                    : Icons.water_drop_outlined,
                size: 13,
                color: future ? AppColors.disabledDark : AppColors.blue,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.color,
    required this.foreground,
    required this.value,
    required this.total,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final Color foreground;
  final int value;
  final int total;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Semantics(
      label: '$label: $value de $total',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: foreground.withValues(alpha: 0.18)),
          ),
          child: Column(
            children: [
              Icon(icon, color: foreground, size: 26),
              const SizedBox(height: 4),
              // Se encoge si no cabe (pantallas angostas o letra grande).
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    CountUpText(
                      value,
                      style: t.headlineSmall?.copyWith(color: foreground),
                    ),
                    Text(
                      ' / $total',
                      style: t.labelMedium?.copyWith(
                        color: foreground.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                label,
                style: t.labelMedium?.copyWith(color: foreground),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MedalTile extends StatelessWidget {
  const _MedalTile({
    required this.medal,
    required this.progress,
    required this.unlocked,
  });

  final Medal medal;
  final (int, int) progress;
  final bool unlocked;

  void _inspect(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final (cur, goal) = progress;
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _MedalBadge(medal: medal, unlocked: unlocked, size: 96),
            const SizedBox(height: 12),
            Text(medal.title, style: t.headlineSmall),
            const SizedBox(height: 4),
            Pill(
              label: unlocked ? '¡Completada!' : 'Bloqueada',
              color: unlocked ? AppColors.mint : AppColors.surfaceBlue,
              foreground: unlocked ? AppColors.greenDeep : AppColors.inkSoft,
            ),
            const SizedBox(height: 14),
            Text(medal.howTo, style: t.bodyLarge, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ProgressBar(value: cur / goal, colors: medal.colors),
            const SizedBox(height: 4),
            Text('${cur.clamp(0, goal)} / $goal', style: t.labelMedium),
            const SizedBox(height: 14),
            AppCard(
              color: unlocked ? AppColors.yellowSoft : AppColors.surfaceTint,
              child: Row(
                children: [
                  Icon(
                    unlocked
                        ? Icons.auto_awesome_rounded
                        : Icons.lock_outline_rounded,
                    color: AppColors.amberInk,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      unlocked ? medal.secret : 'Desbloquéala para descubrir el secreto de su poder.',
                      style: t.bodyMedium?.copyWith(color: AppColors.amberInk),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final (cur, goal) = progress;
    return Pressable(
      onTap: () => _inspect(context),
      semanticLabel:
          '${medal.title}, ${unlocked ? 'conseguida' : 'bloqueada, ${cur.clamp(0, goal)} de $goal'}',
      child: Container(
        height: 132,
        padding: const EdgeInsets.fromLTRB(6, 12, 6, 10),
        decoration: BoxDecoration(
          color: unlocked ? AppColors.surface : AppColors.surfaceBlue,
          borderRadius: BorderRadius.circular(20),
          boxShadow: unlocked
              ? const [
                  BoxShadow(
                    color: Color(0x120B3B66),
                    blurRadius: 14,
                    offset: Offset(0, 5),
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            _MedalBadge(medal: medal, unlocked: unlocked, size: 50),
            const SizedBox(height: 10),
            Expanded(
              child: Text(
                medal.title,
                style: t.labelMedium?.copyWith(
                  color: unlocked ? AppColors.ink : AppColors.inkMuted,
                  height: 1.15,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // Las bloqueadas muestran cuánto falta.
            if (!unlocked)
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: goal == 0 ? 0 : (cur / goal).clamp(0.0, 1.0),
                  minHeight: 5,
                  backgroundColor: AppColors.surface,
                  color: medal.colors.first,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MedalBadge extends StatelessWidget {
  const _MedalBadge({
    required this.medal,
    required this.unlocked,
    required this.size,
  });

  final Medal medal;
  final bool unlocked;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: unlocked
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: medal.colors,
                  )
                : null,
            color: unlocked
                ? null
                : AppColors.dark
                ? AppColors.surfaceBlue
                : const Color(0xFFDCE8F7),
          ),
          child: Icon(
            medal.icon,
            color: unlocked ? Colors.white : AppColors.inkMuted,
            size: size * 0.46,
          ),
        ),
        Positioned(
          bottom: -size * 0.12,
          child: unlocked
              ? const SizedBox.shrink()
              : Container(
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: 13,
                    color: AppColors.inkSoft,
                  ),
                ),
        ),
      ],
    );
  }
}

class _JourneyCard extends StatelessWidget {
  const _JourneyCard({required this.progress, required this.content});

  final ExplorerProgress progress;
  final AppContent content;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final visited = progress.visited.length;
    final pct = (visited / content.places.length * 100).round();
    final colors = {
      Zone.sur: (AppColors.cyan, AppColors.cyanSoft),
      Zone.centro: (AppColors.blue, AppColors.blueSoft),
      Zone.norte: (AppColors.green, AppColors.mintSoft),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(
          title: '¡Mi recorrido por Loja! 🗺️',
          trailing: Pill(label: '$pct% Global', dense: true),
          subtitle: '$visited de ${content.places.length} lugares visitados.',
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            children: [
              for (final z in Zone.values) ...[
                Builder(
                  builder: (context) {
                    final inZone = content.placesInZone(z);
                    final done = inZone
                        .where((p) => progress.visited.contains(p.id))
                        .length;
                    final (color, soft) = colors[z]!;
                    return Column(
                      children: [
                        Row(
                          children: [
                            Icon(z.icon, size: 18, color: color),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${z.label} (${z.longLabel})',
                                style: t.labelMedium?.copyWith(
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                            Pill(
                              label:
                                  '$done de ${inZone.length} (${(done / inZone.length * 100).round()}%)',
                              color: soft,
                              foreground: color == AppColors.green
                                  ? AppColors.greenDeep
                                  : color,
                              dense: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ProgressBar(
                          value: done / inZone.length,
                          colors: [color, color],
                          track: soft,
                        ),
                        const SizedBox(height: 14),
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Botón circular translúcido de la tarjeta del perfil (Tienda, Ajustes).
class _CardAction extends StatelessWidget {
  const _CardAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      semanticLabel: label,
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: const Color(0x33FFFFFF),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0x55FFFFFF), width: 1.5),
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }
}
