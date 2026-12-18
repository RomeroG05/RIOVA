import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/chunky_button.dart';
import '../../core/widgets/hat.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/profile_banner.dart';
import '../../core/widgets/reward_dialog.dart';
import '../../core/widgets/riova_header.dart';
import '../../data/models/catalog.dart';
import '../../viewmodels/content_view_model.dart';
import '../../viewmodels/explorer_view_model.dart';

/// Secciones de la tienda.
enum StoreTab { hats, banners }

/// Algo que se vende en la tienda (sombrero o banner).
typedef _Item = ShopItem;

/// "Tienda": sombreros para el avatar y banners para la tarjeta del perfil.
/// Todo se compra con gotitas DISPONIBLES y algunos artículos piden nivel.
class StoreScreen extends ConsumerStatefulWidget {
  const StoreScreen({super.key, this.initialTab = StoreTab.hats});

  final StoreTab initialTab;

  @override
  ConsumerState<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends ConsumerState<StoreScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _confetti = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late StoreTab _tab = widget.initialTab;
  late String _hat;
  late String _banner;
  int _celebrate = 0;

  @override
  void initState() {
    super.initState();
    final p = ref.read(explorerStateProvider).progress;
    final content = ref.read(catalogProvider);
    _hat = p.equippedHat ?? content.hats.first.id;
    _banner = p.equippedBanner ?? content.banners.first.id;
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  bool get _hats => _tab == StoreTab.hats;

  Future<void> _buy(_Item item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: _hats
            ? HatIcon(hatId: item.id, width: 90)
            : SizedBox(
                width: 150,
                child: BannerSwatch(bannerId: item.id, height: 70),
              ),
        title: Text('¿Comprar ${item.name}?'),
        content: Text(
          'Cuesta ${item.price} 💧. Te quedarán '
          '${ref.read(explorerStateProvider).progress.wallet - item.price} 💧.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Todavía no'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('¡Comprar!'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final ctrl = ref.read(explorerProvider.notifier);
    final result = _hats ? ctrl.buyHat(item) : ctrl.buyBanner(item);
    if (result != Purchase.bought) return;
    HapticFeedback.heavyImpact();
    setState(() => _celebrate++);
    if (!AppMotion.reduced(context)) _confetti.forward(from: 0);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            _hats
                ? '¡Nuevo sombrero! Ya llevas puesto: ${item.name}.'
                : '¡Nuevo banner! Tu perfil ahora luce: ${item.name}.',
          ),
        ),
      );
  }

  void _equip(String? id) {
    final ctrl = ref.read(explorerProvider.notifier);
    _hats ? ctrl.equipHat(id) : ctrl.equipBanner(id);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = ref.watch(explorerStateProvider);
    final p = s.progress;
    final level = s.level.level;

    final content = ref.watch(catalogProvider);
    final items = _hats ? content.hats : content.banners;
    final ownedIds = _hats ? p.ownedHats : p.ownedBanners;
    final equippedId = _hats ? p.equippedHat : p.equippedBanner;
    final item = items.firstWhere(
      (i) => i.id == (_hats ? _hat : _banner),
      orElse: () => items.first,
    );

    // Vista previa: tu tarjeta de perfil con lo que estás mirando.
    final previewHat = _hats ? item.id : p.equippedHat;
    final previewBanner = _hats ? p.equippedBanner : item.id;

    return Scaffold(
      appBar: const RiovaBackBar(title: 'Tienda'),
      // La vista previa queda fija arriba y solo se desplaza la cuadrícula:
      // así cada toque en un artículo se ve al instante en el avatar.
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: StoreTabs(
              value: _tab,
              onChanged: (tab) {
                if (tab == _tab) return;
                HapticFeedback.selectionClick();
                setState(() => _tab = tab);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Stack(
              children: [
                ProfileBanner(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                  bannerId: previewBanner,
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          // Espacio arriba para el sombrero.
                          Padding(
                            padding: const EdgeInsets.only(top: 30),
                            child: TweenAnimationBuilder<double>(
                              key: ValueKey(_celebrate),
                              tween: Tween(
                                begin: _celebrate == 0 ? 1 : 1.2,
                                end: 1,
                              ),
                              duration: AppMotion.of(
                                context,
                                const Duration(milliseconds: 600),
                              ),
                              curve: AppMotion.playful,
                              builder: (context, v, child) =>
                                  Transform.scale(scale: v, child: child),
                              child: AnimatedSwitcher(
                                duration: AppMotion.of(
                                  context,
                                  AppMotion.medium,
                                ),
                                switchInCurve: AppMotion.playful,
                                transitionBuilder: (child, anim) =>
                                    ScaleTransition(
                                      scale: Tween(
                                        begin: 0.85,
                                        end: 1.0,
                                      ).animate(anim),
                                      child: FadeTransition(
                                        opacity: anim,
                                        child: child,
                                      ),
                                    ),
                                child: WithHat(
                                  key: ValueKey(previewHat),
                                  hatId: previewHat,
                                  size: 84,
                                  child: Container(
                                    width: 84,
                                    height: 84,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE6F6FD),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 4,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      s.profile?.avatar.emoji ?? '💧',
                                      style: const TextStyle(fontSize: 42),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: _WalletPill(wallet: p.wallet),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  item.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.titleLarge?.copyWith(
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.bodySmall?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.92),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _actionFor(
                        item,
                        owned: ownedIds.contains(item.id),
                        equipped: equippedId == item.id,
                        wallet: p.wallet,
                        level: level,
                      ),
                    ],
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _confetti,
                      builder: (context, _) => CustomPaint(
                        painter: ConfettiPainter(_confetti.value),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              key: ValueKey(_tab),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _hats ? 'Sombreros' : 'Banners',
                        style: t.titleLarge,
                      ),
                    ),
                    Pill(
                      label: '${ownedIds.length}/${items.length} tuyos',
                      dense: true,
                      color: AppColors.cyanSoft,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, box) {
                    const gap = 10.0;
                    final w = (box.maxWidth - gap * 2) / 3;
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (final (i, it) in items.indexed)
                          SizedBox(
                            width: w,
                            child: EntranceFade(
                              index: i.clamp(0, 6),
                              child: _StoreTile(
                                item: it,
                                preview: _hats
                                    ? HatIcon(hatId: it.id, width: 58)
                                    : BannerSwatch(bannerId: it.id, height: 38),
                                selected: it.id == item.id,
                                owned: ownedIds.contains(it.id),
                                equipped: equippedId == it.id,
                                wallet: p.wallet,
                                levelLocked: level < it.minLevel,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(
                                    () =>
                                        _hats ? _hat = it.id : _banner = it.id,
                                  );
                                },
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Misma lógica para sombreros y banners: quitar · usar · bloqueado por
  /// nivel · faltan gotitas · comprar.
  ChunkyButton _actionFor(
    _Item item, {
    required bool owned,
    required bool equipped,
    required int wallet,
    required int level,
  }) {
    final missing = item.price - wallet;
    if (equipped) {
      return ChunkyButton(
        label: _hats ? 'Quitármelo' : 'Quitar banner',
        tone: ChunkyTone.soft,
        leading: Icons.do_not_disturb_on_outlined,
        onPressed: () => _equip(null),
      );
    }
    if (owned) {
      return ChunkyButton(
        label: _hats ? 'Ponérmelo' : 'Usar en mi perfil',
        tone: ChunkyTone.teal,
        leading: _hats ? Icons.checkroom_rounded : Icons.wallpaper_rounded,
        singleLine: true,
        onPressed: () {
          HapticFeedback.selectionClick();
          _equip(item.id);
        },
      );
    }
    if (level < item.minLevel) {
      return ChunkyButton(
        label: 'Se desbloquea en el Nivel ${item.minLevel}',
        leading: Icons.lock_outline_rounded,
        singleLine: true,
        onPressed: null,
      );
    }
    if (missing > 0) {
      // Camino claro para conseguirlas: ir a jugar.
      return ChunkyButton(
        label: 'Te faltan $missing 💧 · ¡A jugar!',
        tone: ChunkyTone.cyan,
        leading: Icons.sports_esports_rounded,
        singleLine: true,
        onPressed: () => context.go(Routes.games),
      );
    }
    return ChunkyButton(
      label: 'Comprar por ${item.price} 💧',
      tone: ChunkyTone.green,
      leading: Icons.shopping_bag_outlined,
      singleLine: true,
      onPressed: () => _buy(item),
    );
  }
}

class _WalletPill extends StatelessWidget {
  const _WalletPill({required this.wallet});

  final int wallet;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.water_drop_rounded, color: AppColors.teal, size: 18),
          const SizedBox(width: 4),
          CountUpText(
            wallet,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: AppColors.teal),
          ),
        ],
      ),
    );
  }
}

/// Selector "Sombreros | Banners" con indicador deslizante.
class StoreTabs extends StatelessWidget {
  const StoreTabs({super.key, required this.value, required this.onChanged});

  final StoreTab value;
  final ValueChanged<StoreTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    const options = [
      (StoreTab.hats, 'Sombreros', Icons.checkroom_rounded),
      (StoreTab.banners, 'Banners', Icons.wallpaper_rounded),
    ];
    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceBlue,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            alignment: value == StoreTab.hats
                ? Alignment.centerLeft
                : Alignment.centerRight,
            duration: AppMotion.of(context, AppMotion.medium),
            curve: AppMotion.easeInOut,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x140B3B66),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final (tab, label, icon) in options)
                Expanded(
                  child: Semantics(
                    selected: tab == value,
                    button: true,
                    label: label,
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(tab),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                icon,
                                size: 18,
                                color: tab == value
                                    ? AppColors.blue
                                    : AppColors.inkSoft,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                label,
                                style: t.labelLarge?.copyWith(
                                  color: tab == value
                                      ? AppColors.blue
                                      : AppColors.inkSoft,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StoreTile extends StatelessWidget {
  const _StoreTile({
    required this.item,
    required this.preview,
    required this.selected,
    required this.owned,
    required this.equipped,
    required this.wallet,
    required this.levelLocked,
    required this.onTap,
  });

  final _Item item;
  final Widget preview;
  final bool selected;
  final bool owned;
  final bool equipped;
  final int wallet;

  /// Aún no se alcanza el nivel mínimo del artículo.
  final bool levelLocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final affordable = wallet >= item.price;
    // "¡Ya te alcanza!": se puede comprar ahora mismo.
    final buyable = !owned && !levelLocked && affordable;
    final saving = !owned && !levelLocked && !affordable;
    final Widget footer = equipped
        ? Pill(
            label: 'Puesto',
            icon: Icons.check_rounded,
            dense: true,
            color: AppColors.mint,
            foreground: AppColors.greenDeep,
          )
        : owned
        ? Pill(label: 'Tuyo', dense: true, color: AppColors.cyanSoft)
        : levelLocked
        ? Pill(
            label: 'Nivel ${item.minLevel}',
            icon: Icons.lock_outline_rounded,
            dense: true,
            color: AppColors.surfaceBlue,
            foreground: AppColors.inkSoft,
          )
        : Pill(
            label: '${item.price}',
            icon: Icons.water_drop_rounded,
            dense: true,
            color: buyable ? AppColors.green : AppColors.surfaceBlue,
            foreground: buyable ? Colors.white : AppColors.inkSoft,
          );
    final borderColor = selected
        ? AppColors.teal
        : buyable
        ? AppColors.green
        : AppColors.outline;
    return Pressable(
      onTap: onTap,
      semanticLabel:
          '${item.name}, ${owned
              ? 'comprado'
              : levelLocked
              ? 'se desbloquea en el nivel ${item.minLevel}'
              : buyable
              ? '${item.price} gotitas, ya te alcanza'
              : '${item.price} gotitas, tienes $wallet'}',
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.fast),
        curve: AppMotion.easeOut,
        height: 142,
        padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.blueSoft : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: borderColor,
            width: selected || buyable ? 2.5 : 1.5,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x100B3B66),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            SizedBox(
              height: 40,
              child: Center(
                child: Opacity(
                  opacity: owned || buyable ? 1 : 0.55,
                  child: preview,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Text(
                item.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.labelMedium?.copyWith(height: 1.15),
              ),
            ),
            FittedBox(fit: BoxFit.scaleDown, child: footer),
            // Barra de ahorro: cuánto llevas para comprarlo.
            if (saving) ...[
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: (wallet / item.price).clamp(0.0, 1.0),
                  minHeight: 5,
                  backgroundColor: AppColors.surfaceBlue,
                  color: AppColors.cyan,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
