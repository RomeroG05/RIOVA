import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/illustrations/scene_painter.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/riova_header.dart';
import '../../data/models/place.dart';
import '../../viewmodels/explorer_view_model.dart';
import '../../viewmodels/tts_view_model.dart';
import 'widgets/place_sections.dart';
import 'widgets/place_interactive.dart';

import '../../viewmodels/content_view_model.dart';

/// Pantalla "Explorando [lugar]": ficha educativa del sector.
class PlaceScreen extends ConsumerStatefulWidget {
  const PlaceScreen({super.key, required this.placeId});

  final String placeId;

  @override
  ConsumerState<PlaceScreen> createState() => _PlaceScreenState();
}

class _PlaceScreenState extends ConsumerState<PlaceScreen>
    with SingleTickerProviderStateMixin {
  // Se obtiene en initState: en dispose ya no es seguro usar `ref`.
  late final TtsViewModel _tts;
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tts = ref.read(ttsProvider.notifier);
    _tabs = TabController(length: 4, vsync: this);
    // Al cambiar de pestaña se deja de leer en voz alta la anterior.
    _tabs.addListener(() {
      if (_tabs.indexIsChanging) _tts.stop();
    });
  }

  @override
  void dispose() {
    // Al salir de la ficha, deja de leer en voz alta.
    _tts.stop();
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final place = ref.watch(catalogProvider).placeById(widget.placeId);
    if (place == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Este sector no existe.')),
      );
    }

    // Cada pestaña es corta para que casi no haga falta desplazarse.
    final pages = <List<Widget>>[
      [
        StorySection(place: place),
        FactCard(place: place),
        TimelineSection(place: place),
        VoicesSection(place: place),
      ],
      [
        LiveConditions(place: place),
        ProblemsSection(place: place),
        BeforeAfterSection(place: place),
      ],
      [GallerySection(place: place), SpeciesSection(place: place)],
      [GuardianChecklist(place: place), PlaceQuiz(place: place)],
    ];

    return Scaffold(
      appBar: const RiovaBackBar(),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: _Hero(place: place),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _PlaceTabs(controller: _tabs, place: place),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                for (final page in pages)
                  ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
                    itemCount: page.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 22),
                    itemBuilder: (context, i) =>
                        EntranceFade(index: i, child: page[i]),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Pestañas con emoji: Historia, Río hoy, Naturaleza y Misión.
class _PlaceTabs extends ConsumerWidget {
  const _PlaceTabs({required this.controller, required this.place});

  final TabController controller;
  final Place place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = ref.watch(
      explorerStateProvider.select(
        (s) =>
            s.progress.checklists.contains(place.id) &&
            s.progress.quizzes.contains(place.id),
      ),
    );
    final t = Theme.of(context).textTheme;
    Tab tab(String emoji, String label, {Widget? badge}) => Tab(
      height: 56,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 20)),
              if (badge != null) Positioned(right: -10, top: -4, child: badge),
            ],
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, maxLines: 1, style: t.labelMedium),
          ),
        ],
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceTint,
        borderRadius: BorderRadius.circular(18),
      ),
      child: TabBar(
        controller: controller,
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorPadding: const EdgeInsets.all(4),
        indicator: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.teal, width: 2),
        ),
        labelColor: AppColors.teal,
        unselectedLabelColor: AppColors.inkSoft,
        labelPadding: const EdgeInsets.symmetric(horizontal: 2),
        splashBorderRadius: BorderRadius.circular(14),
        tabs: [
          tab('📖', 'Historia'),
          tab('🔬', 'Río hoy'),
          tab('🐦', 'Naturaleza'),
          tab(
            '🛡️',
            'Misión',
            badge: done
                ? Icon(
                    Icons.check_circle_rounded,
                    size: 14,
                    color: AppColors.greenDeep,
                  )
                : Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: AppColors.red,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.surface, width: 1.5),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Hero extends ConsumerWidget {
  const _Hero({required this.place});

  final Place place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final catalog = ref.watch(catalogProvider);
    final visited = ref.watch(
      explorerStateProvider.select(
        (s) => s.progress.visited.contains(place.id),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: SizedBox(
        height: 170,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              place.cover.asset,
              fit: BoxFit.cover,
              // Si faltara el archivo, se ve la ilustración del sector.
              errorBuilder: (_, _, _) => SceneIllustration(spec: place.scene),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x000B2236), Color(0xE00B2236)],
                  stops: [0.3, 1],
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              top: 12,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    child: Pill(
                      label:
                          '${place.river.shortLabel} • Parada ${catalog.stopNumber(place)}',
                      icon: Icons.place_outlined,
                      color: AppColors.teal,
                      foreground: Colors.white,
                      dense: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (visited)
                    Pill(
                      label: 'Sello ✓',
                      icon: Icons.verified_rounded,
                      color: AppColors.mint,
                      foreground: AppColors.greenDeep,
                      dense: true,
                    )
                  else
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: _ScanButton(
                          reward: catalog.economy.visit,
                          onTap: () =>
                              context.push(Routes.scan(placeId: place.id)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '¡Exploremos ${place.shortName}!',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.headlineSmall?.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    place.tagline,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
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
}

/// Botón pequeño para escanear el tótem del sendero y ganar el sello.
class _ScanButton extends StatelessWidget {
  const _ScanButton({required this.reward, required this.onTap});

  final int reward;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      semanticLabel: 'Escanear el tótem para ganar el sello y $reward gotitas',
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.greenDeep,
          borderRadius: BorderRadius.circular(999),
          boxShadow: const [
            BoxShadow(
              color: Color(0x40000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.qr_code_scanner_rounded,
              size: 18,
              color: Colors.white,
            ),
            const SizedBox(width: 6),
            Text(
              'Escanear +$reward 💧',
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}
