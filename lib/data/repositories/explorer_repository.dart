import 'dart:convert';

import 'package:meta/meta.dart';

import '../models/explorer.dart';
import '../models/game.dart';
import '../models/level.dart';
import '../models/place.dart';
import '../remote/auth_remote.dart';
import '../remote/user_remote.dart';
import 'legacy_progress_store.dart';

/// Perfil y avance guardados del explorador.
@immutable
class ExplorerSnapshot {
  const ExplorerSnapshot({
    this.profile,
    this.progress = const ExplorerProgress(),
    this.fromLegacy = false,
  });

  final ExplorerProfile? profile;
  final ExplorerProgress progress;

  /// `true` si vino del almacenamiento antiguo del teléfono y todavía hay
  /// que subirlo a la nube.
  final bool fromLegacy;
}

/// Persistencia del explorador.
abstract interface class ExplorerRepository {
  Future<ExplorerSnapshot> load();

  Future<void> save(
    ExplorerProfile? profile,
    ExplorerProgress progress,
    LevelProgress level,
  );

  /// Historial: tótem escaneado por primera vez.
  Future<void> recordVisit(Place place);

  /// Historial: partida terminada de un minijuego.
  Future<void> recordGame(GameId id, {required bool won, required int score});

  /// Borra todo y empieza con una identidad nueva.
  Future<void> reset();
}

/// Explorador en `users/{uid}` de Firestore, con sesión anónima.
///
/// La primera vez migra el avance que versiones anteriores de la app
/// guardaban solo en el teléfono, y luego lo borra de ahí.
class FirestoreExplorerRepository implements ExplorerRepository {
  FirestoreExplorerRepository(this._auth, this._users, [this._legacy]);

  final AuthRemote _auth;
  final UserRemote _users;
  final LegacyProgressStore? _legacy;

  Future<String> _uid() async => _auth.uid ?? await _auth.ensureSignedIn();

  @override
  Future<ExplorerSnapshot> load() async {
    final uid = await _uid();
    final legacy = await _legacy?.read();
    final data = await _users.load(uid);
    final remote = data == null ? null : _fromDoc(data);
    if (legacy != null) {
      // El teléfono era la fuente de verdad hasta ahora: se sube y se borra.
      // Si la nube ya tiene más avance (se copió antes), gana la nube.
      if (remote == null ||
          legacy.progress.gotitas >= remote.progress.gotitas) {
        return legacy;
      }
      await _legacy?.clear();
    }
    return remote ?? const ExplorerSnapshot();
  }

  static ExplorerSnapshot _fromDoc(Map<String, Object?> data) {
    final profile = data['profile'];
    final progress = data['progress'];
    return ExplorerSnapshot(
      profile: profile is Map
          ? ExplorerProfile.fromJson(profile.cast<String, Object?>())
          : null,
      progress: progress is Map
          ? ExplorerProgress.fromJson(progress.cast<String, Object?>())
          : const ExplorerProgress(),
    );
  }

  @override
  Future<void> save(
    ExplorerProfile? profile,
    ExplorerProgress progress,
    LevelProgress level,
  ) async {
    await _users.save(
      await _uid(),
      // Ida y vuelta por JSON: solo tipos que Firestore acepta.
      profile: profile == null ? null : _plain(profile.toJson()),
      progress: _plain(progress.toJson()),
      level: level.level,
      levelTitle: level.current.title,
      visitedCount: progress.visited.length,
    );
    // Ya está en la nube (o en la cola de Firestore): se borra la copia vieja.
    await _legacy?.clear();
  }

  @override
  Future<void> recordVisit(Place place) async => _users.addVisit(
    await _uid(),
    placeId: place.id,
    code: place.code,
    name: place.name,
  );

  @override
  Future<void> recordGame(
    GameId id, {
    required bool won,
    required int score,
  }) async =>
      _users.addGame(await _uid(), game: id.name, won: won, score: score);

  @override
  Future<void> reset() async {
    final uid = _auth.uid;
    if (uid != null) await _users.delete(uid);
    await _legacy?.clear();
    await _auth.renew();
  }

  static Map<String, Object?> _plain(Map<String, Object?> json) =>
      (jsonDecode(jsonEncode(json)) as Map).cast<String, Object?>();
}

/// Explorador en memoria (tests y vistas previas). Serializa a JSON igual
/// que la versión real, así los tests también cubren el formato guardado.
class InMemoryExplorerRepository implements ExplorerRepository {
  InMemoryExplorerRepository({
    ExplorerProfile? profile,
    ExplorerProgress? progress,
  }) : _profile = profile == null ? null : jsonEncode(profile.toJson()),
       _progress = progress == null ? null : jsonEncode(progress.toJson());

  String? _profile;
  String? _progress;
  final visits = <String>[];
  final plays = <(GameId, bool, int)>[];
  int resets = 0;

  ExplorerProfile? get savedProfile => _profile == null
      ? null
      : ExplorerProfile.fromJson(jsonDecode(_profile!) as Map<String, Object?>);

  ExplorerProgress get savedProgress => _progress == null
      ? const ExplorerProgress()
      : ExplorerProgress.fromJson(
          jsonDecode(_progress!) as Map<String, Object?>,
        );

  @override
  Future<ExplorerSnapshot> load() async =>
      ExplorerSnapshot(profile: savedProfile, progress: savedProgress);

  @override
  Future<void> save(
    ExplorerProfile? profile,
    ExplorerProgress progress,
    LevelProgress level,
  ) async {
    _profile = profile == null ? null : jsonEncode(profile.toJson());
    _progress = jsonEncode(progress.toJson());
  }

  @override
  Future<void> recordVisit(Place place) async => visits.add(place.id);

  @override
  Future<void> recordGame(
    GameId id, {
    required bool won,
    required int score,
  }) async => plays.add((id, won, score));

  @override
  Future<void> reset() async {
    _profile = null;
    _progress = null;
    resets++;
  }
}
