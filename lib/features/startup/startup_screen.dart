import 'package:material_ui/material_ui.dart';

import '../../core/mascot/rio_mascot.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/chunky_button.dart';

/// Pantalla mientras llegan el contenido y el explorador desde Firebase, o
/// si no se pudieron descargar (con "Reintentar").
class StartupScreen extends StatelessWidget {
  const StartupScreen({super.key, this.error, this.onRetry});

  /// Mensaje de error; `null` mientras carga.
  final String? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final failed = error != null;
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: AppColors.dark
                ? const [Color(0xFF0A1626), Color(0xFF123150)]
                : const [Color(0xFFE3F2FD), Color(0xFFC6E4FB)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RioMascot(
                    size: 120,
                    mood: failed ? MascotMood.sad : MascotMood.thinking,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    failed
                        ? '¡Ups! No llegó la aventura'
                        : 'Preparando la aventura…',
                    style: t.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  if (failed) ...[
                    Text(
                      error!,
                      style: t.bodyLarge?.copyWith(color: AppColors.inkSoft),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 22),
                    ChunkyButton(
                      label: 'Reintentar',
                      leading: Icons.refresh_rounded,
                      tone: ChunkyTone.cyan,
                      onPressed: onRetry,
                    ),
                  ] else
                    const SizedBox(
                      width: 36,
                      height: 36,
                      child: CircularProgressIndicator(strokeWidth: 4),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
