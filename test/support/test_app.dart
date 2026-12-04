import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riova/core/theme/app_theme.dart';
import 'package:riova/data/models/app_content.dart';
import 'package:riova/data/models/app_settings.dart';
import 'package:riova/data/models/explorer.dart';
import 'package:riova/data/models/river_reading.dart';
import 'package:riova/data/remote/codecs/content_codec.dart';
import 'package:riova/data/repositories/content_repository.dart';
import 'package:riova/data/repositories/explorer_repository.dart';
import 'package:riova/data/repositories/sensor_repository.dart';
import 'package:riova/data/repositories/settings_repository.dart';
import 'package:riova/data/repositories/stats_repository.dart';
import 'package:riova/data/services/location_service.dart';
import 'package:riova/data/services/tts_service.dart';
import 'package:riova/viewmodels/content_view_model.dart';
import 'package:riova/viewmodels/explorer_view_model.dart';
import 'package:riova/viewmodels/games/game_session.dart';
import 'package:riova/viewmodels/map_view_model.dart';
import 'package:riova/viewmodels/providers.dart';

/// El contenido que se sube a Firestore (firebase/seed.json), leído con el
/// mismo codec que usa la app. Así los tests prueban los datos reales.
final AppContent seedContent = () {
  final raw = jsonDecode(File('firebase/seed.json').readAsStringSync()) as Map;
  return ContentCodec.contentFromDocs({
    for (final MapEntry(:key, :value) in raw.entries)
      key as String: {
        for (final MapEntry(key: id, value: doc) in (value as Map).entries)
          id as String: (doc as Map).cast<String, Object?>(),
      },
  });
}();

/// Una lectura del simulador por sector (como si el contenedor estuviera
/// levantado). Sauces Norte II en alerta, el resto limpio.
Map<String, RiverReading> sampleReadings(AppContent content) => {
  for (final p in content.places)
    p.id: RiverReading(
      quality: p.id == 'sauces2' ? 70 : 88,
      level: 0.8,
      temperature: 15,
      ph: 7.3,
      at: DateTime(2026, 12, 4),
    ),
};

/// GPS falso: siempre en el centro de Loja.
class FakeLocationService implements LocationService {
  const FakeLocationService();
  static const here = LatLng(-3.9931, -79.2042);

  @override
  Future<LatLng> current() async => here;

  @override
  Stream<LatLng> watch() => const Stream.empty();
}

/// Dobles de prueba de todas las fuentes de datos (sin Firebase, sin
/// almacenamiento del teléfono, sin voz ni GPS).
class TestDeps {
  TestDeps({
    ExplorerProfile? profile,
    ExplorerProgress? progress,
    AppContent? content,
    AppSettings settings = const AppSettings(),
    int seed = 7,
    this.contentRepository,
    SensorRepository? sensorRepository,
  }) : sensorRepository =
           sensorRepository ??
           InMemorySensorRepository(sampleReadings(content ?? seedContent)),
       explorer = InMemoryExplorerRepository(
         profile: profile,
         progress: progress,
       ),
       content = content ?? seedContent,
       settings = InMemorySettingsRepository(settings),
       random = math.Random(seed);

  final InMemoryExplorerRepository explorer;
  final stats = InMemoryStatsRepository();
  final AppContent content;
  final InMemorySettingsRepository settings;
  final math.Random random;

  /// Por defecto, [content] fijo en memoria.
  final ContentRepository? contentRepository;
  final SensorRepository sensorRepository;

  List<Override> get overrides => [
    contentRepositoryProvider.overrideWithValue(
      contentRepository ?? InMemoryContentRepository(content),
    ),
    explorerRepositoryProvider.overrideWithValue(explorer),
    statsRepositoryProvider.overrideWithValue(stats),
    sensorRepositoryProvider.overrideWithValue(sensorRepository),
    settingsRepositoryProvider.overrideWithValue(settings),
    ttsServiceProvider.overrideWithValue(SilentTtsService()),
    locationServiceProvider.overrideWithValue(const FakeLocationService()),
    gameRandomProvider.overrideWithValue(random),
  ];

  /// Contenedor con el contenido y el explorador ya cargados.
  Future<ProviderContainer> container() async {
    final c = ProviderContainer(overrides: overrides);
    addTearDown(c.dispose);
    await load(c);
    return c;
  }

  /// Carga contenido y explorador. Se quedan escuchados (como lo hace la
  /// app con la puerta de carga): en Riverpod 3 un provider sin oyentes se
  /// pausa.
  static Future<void> load(ProviderContainer c) async {
    c.listen(contentProvider, (_, _) {});
    c.listen(explorerProvider, (_, _) {});
    await c.read(explorerProvider.future);
  }
}

/// Explorador de prueba con perfil creado.
const testProfile = ExplorerProfile(
  name: 'Exploradora',
  avatar: ExplorerAvatar.nutria,
  age: 7,
);

/// Monta [child] como lo vería un teléfono angosto (360 × 740 dp) con la
/// fuente del sistema al 115 %: el caso que produjo "OVERFLOWED BY 13
/// PIXELS" en un dispositivo real.
Future<ProviderContainer> pumpNarrow(
  WidgetTester tester,
  Widget child, {
  TestDeps? deps,
  ThemeData? theme,
}) async {
  tester.view.physicalSize = const Size(1080, 2220);
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = 1.15;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  return pumpWithDeps(tester, child, deps: deps, theme: theme);
}

/// Monta [child] con los dobles de prueba ya cargados (como detrás de la
/// puerta de carga de `app.dart`).
Future<ProviderContainer> pumpWithDeps(
  WidgetTester tester,
  Widget child, {
  TestDeps? deps,
  ThemeData? theme,
}) async {
  final d = deps ?? TestDeps(profile: testProfile);
  final c = ProviderContainer(overrides: d.overrides);
  addTearDown(c.dispose);
  await tester.runAsync(() => TestDeps.load(c));
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(theme: theme ?? AppTheme.light(), home: child),
    ),
  );
  await tester.pump(const Duration(milliseconds: 800));
  return c;
}
