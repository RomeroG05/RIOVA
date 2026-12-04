import 'package:meta/meta.dart';

/// Descripción declarativa de una escena ilustrada de río.
///
/// Es un dato puro (los colores van como enteros ARGB): la vista la convierte
/// en dibujo con `ScenePainter`. Se guarda en Firestore como mapa.
@immutable
class SceneSpec {
  const SceneSpec({
    this.skyTop = 0xFFBFE4FB,
    this.skyBottom = 0xFFEAF6FE,
    this.mountains = true,
    this.city = false,
    this.willows = 4,
    this.bridge = false,
    this.path = false,
    this.lake = false,
    this.rain = false,
    this.birds = true,
    this.erosion = 0,
    this.waterLevel = 0,
    this.seed = 1,
  });

  /// Colores del cielo (ARGB).
  final int skyTop;
  final int skyBottom;
  final bool mountains;
  final bool city;
  final int willows;
  final bool bridge;
  final bool path;
  final bool lake;
  final bool rain;
  final bool birds;

  /// 0 = orilla protegida, 1 = orilla erosionada (sin árboles, agua turbia).
  final double erosion;

  /// 0 = caudal normal, 1 = crecida máxima.
  final double waterLevel;
  final int seed;

  SceneSpec copyWith({double? erosion, double? waterLevel, bool? rain}) =>
      SceneSpec(
        skyTop: skyTop,
        skyBottom: skyBottom,
        mountains: mountains,
        city: city,
        willows: willows,
        bridge: bridge,
        path: path,
        lake: lake,
        rain: rain ?? this.rain,
        birds: birds,
        erosion: erosion ?? this.erosion,
        waterLevel: waterLevel ?? this.waterLevel,
        seed: seed,
      );

  Map<String, Object?> toMap() => {
    'skyTop': skyTop,
    'skyBottom': skyBottom,
    'mountains': mountains,
    'city': city,
    'willows': willows,
    'bridge': bridge,
    'path': path,
    'lake': lake,
    'rain': rain,
    'birds': birds,
    'erosion': erosion,
    'waterLevel': waterLevel,
    'seed': seed,
  };

  /// Campos ausentes o inválidos toman el valor por defecto.
  factory SceneSpec.fromMap(Object? raw) {
    if (raw is! Map) return const SceneSpec();
    const d = SceneSpec();
    int i(String k, int f) => raw[k] is num ? (raw[k] as num).toInt() : f;
    double n(String k, double f) =>
        raw[k] is num ? (raw[k] as num).toDouble() : f;
    bool b(String k, bool f) => raw[k] is bool ? raw[k] as bool : f;
    return SceneSpec(
      skyTop: i('skyTop', d.skyTop),
      skyBottom: i('skyBottom', d.skyBottom),
      mountains: b('mountains', d.mountains),
      city: b('city', d.city),
      willows: i('willows', d.willows),
      bridge: b('bridge', d.bridge),
      path: b('path', d.path),
      lake: b('lake', d.lake),
      rain: b('rain', d.rain),
      birds: b('birds', d.birds),
      erosion: n('erosion', d.erosion),
      waterLevel: n('waterLevel', d.waterLevel),
      seed: i('seed', d.seed),
    );
  }

  // Escenas predefinidas (las usan las pantallas para sus fondos).
  static const valley = SceneSpec(city: true, willows: 3, seed: 3);
  static const park = SceneSpec(willows: 5, bridge: true, path: true, seed: 7);
  static const river = SceneSpec(willows: 3, seed: 11, birds: true);
  static const nature = SceneSpec(
    willows: 7,
    seed: 5,
    skyTop: 0xFFCDEBD9,
    skyBottom: 0xFFF0FBF4,
  );
  static const jipiro = SceneSpec(
    lake: true,
    willows: 4,
    bridge: true,
    seed: 9,
  );
  static const storm = SceneSpec(
    rain: true,
    willows: 2,
    city: true,
    waterLevel: 0.6,
    birds: false,
    skyTop: 0xFF9DB3C8,
    skyBottom: 0xFFD5E2EC,
    seed: 4,
  );
}
