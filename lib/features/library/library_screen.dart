import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/illustrations/scene_painter.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/riova_header.dart';
import '../../viewmodels/tts_view_model.dart';
import '../place/widgets/place_sections.dart';
import '../../viewmodels/content_view_model.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  // Se obtiene en initState: en dispose ya no es seguro usar `ref`.
  late final TtsViewModel _tts;

  @override
  void initState() {
    super.initState();
    _tts = ref.read(ttsProvider.notifier);
  }

  int? _open;

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: const RiovaBackBar(title: 'Biblioteca del Agua'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          EntranceFade(
            child: Text(
              'Historias, cuentos y datos curiosos de nuestra fauna y flora. Toca una para leerla o escucharla.',
              style: t.bodyLarge?.copyWith(color: AppColors.inkSoft),
            ),
          ),
          const SizedBox(height: 16),
          for (final (i, s) in ref.watch(catalogProvider).stories.indexed) ...[
            EntranceFade(
              index: i + 1,
              child: Pressable(
                scale: 0.99,
                onTap: () => setState(() => _open = _open == i ? null : i),
                semanticLabel: s.title,
                child: AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: AppColors.surfaceTint,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                s.emoji,
                                style: const TextStyle(fontSize: 28),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Pill(
                                    label: s.kind,
                                    dense: true,
                                    color: AppColors.mintSoft,
                                    foreground: AppColors.greenDeep,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(s.title, style: t.titleMedium),
                                  Text(s.summary, style: t.bodySmall),
                                ],
                              ),
                            ),
                            AnimatedRotation(
                              turns: _open == i ? 0.5 : 0,
                              duration: AppMotion.of(context, AppMotion.fast),
                              child: Icon(
                                Icons.expand_more_rounded,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AnimatedSize(
                        duration: AppMotion.of(context, AppMotion.medium),
                        curve: AppMotion.easeOut,
                        alignment: Alignment.topCenter,
                        child: _open == i
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    height: 140,
                                    width: double.infinity,
                                    child: SceneIllustration(spec: s.scene),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(s.body, style: t.bodyLarge),
                                        const SizedBox(height: 12),
                                        ListenButton(
                                          id: 'library-$i',
                                          text: '${s.title}. ${s.body}',
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : const SizedBox(width: double.infinity),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
