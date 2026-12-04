import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/remote/firebase_bootstrap.dart';
import 'data/repositories/settings_repository.dart';
import 'viewmodels/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // App pensada para teléfono en vertical; diseño de borde a borde.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Ajustes del dispositivo (tema, letra): se leen antes del primer cuadro.
  final settings = await PrefsSettingsRepository.open();
  // Contenido y avance viven en Firebase (proyecto `appriova`).
  await FirebaseBootstrap.init();

  runApp(
    ProviderScope(
      overrides: [settingsRepositoryProvider.overrideWithValue(settings)],
      child: const RiovaApp(),
    ),
  );
}
