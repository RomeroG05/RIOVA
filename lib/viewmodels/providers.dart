import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/remote/auth_remote.dart';
import '../data/remote/content_remote.dart';
import '../data/remote/sensor_remote.dart';
import '../data/remote/stats_remote.dart';
import '../data/remote/user_remote.dart';
import '../data/repositories/content_repository.dart';
import '../data/repositories/explorer_repository.dart';
import '../data/repositories/legacy_progress_store.dart';
import '../data/repositories/sensor_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/stats_repository.dart';
import '../data/services/tts_service.dart';

// Inyección de dependencias: los ViewModels piden sus repositorios aquí.
// Por defecto son los de Firebase (requieren `FirebaseBootstrap.init()`);
// los tests los sustituyen con `overrideWithValue` por versiones en memoria.

final contentRepositoryProvider = Provider<ContentRepository>(
  (ref) => FirestoreContentRepository(
    ContentRemote(FirebaseFirestore.instance),
  ),
);

final explorerRepositoryProvider = Provider<ExplorerRepository>(
  (ref) => FirestoreExplorerRepository(
    AuthRemote(FirebaseAuth.instance),
    UserRemote(FirebaseFirestore.instance),
    LegacyProgressStore(SharedPreferencesAsync()),
  ),
);

final statsRepositoryProvider = Provider<StatsRepository>(
  (ref) => FirestoreStatsRepository(StatsRemote(FirebaseFirestore.instance)),
);

final sensorRepositoryProvider = Provider<SensorRepository>(
  (ref) => FirestoreSensorRepository(SensorRemote(FirebaseFirestore.instance)),
);

/// Se sobrescribe en `main()` con [PrefsSettingsRepository] ya abierto.
final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => InMemorySettingsRepository(),
);

final ttsServiceProvider = Provider<TtsService>((ref) {
  final tts = FlutterTtsService(0.45);
  ref.onDispose(tts.dispose);
  return tts;
});
