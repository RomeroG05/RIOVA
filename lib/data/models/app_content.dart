import 'package:latlong2/latlong.dart';
import 'package:meta/meta.dart';

import 'catalog.dart';
import 'game.dart';
import 'game_decks.dart';
import 'level.dart';
import 'medal.dart';
import 'place.dart';
import 'river_reading.dart';
import 'scene_spec.dart';

/// Trazado de los ríos para el mapa (`meta/map`).
@immutable
class RiverMap {
  const RiverMap({
    required this.center,
    required this.confluence,
    required this.malacatos,
    required this.zamora,
  });

  /// Centro del valle de Loja (parque central) para encuadrar el mapa.
  final LatLng center;

  /// Punto donde el Malacatos y el Zamora Huayco forman el río Zamora.
  final LatLng confluence;
  final List<LatLng> malacatos;
  final List<LatLng> zamora;
}

/// Acción de "¡Sé Guardián del Río!" de las fichas de sector.
@immutable
class GuardianAction {
  const GuardianAction(this.emoji, this.text);
  final String emoji;
  final String text;
}

/// Relato de la Biblioteca del Agua (`stories/{n}`).
@immutable
class LibraryStory {
  const LibraryStory({
    required this.emoji,
    required this.title,
    required this.kind,
    required this.summary,
    required this.body,
    required this.scene,
  });

  final String emoji;
  final String title;
  final String kind;
  final String summary;
  final String body;
  final SceneSpec scene;
}

/// Todo el contenido de la app, tal como llega de Cloud Firestore.
///
/// Inmutable: si el equipo edita algo en la consola, el repositorio entrega
/// un [AppContent] nuevo y las pantallas se redibujan solas.
@immutable
class AppContent {
  AppContent({
    required List<Place> places,
    required this.quizBank,
    required this.games,
    required this.medals,
    required this.missions,
    required this.hats,
    required this.banners,
    required this.levels,
    required this.economy,
    required this.riverMap,
    required this.guardianActions,
    required this.credit,
    required this.welcomeFacts,
    required this.stories,
    required this.decks,
    required this.sensors,
  }) : places = List.unmodifiable(
         [...places]..sort((a, b) => a.totem.compareTo(b.totem)),
       );

  /// Los sectores, ordenados por número de tótem (de sur a norte).
  final List<Place> places;
  final List<QuizQuestion> quizBank;
  final List<GameInfo> games;
  final List<Medal> medals;
  final List<DailyMission> missions;
  final List<HatInfo> hats;
  final List<BannerInfo> banners;

  /// Tabla de niveles ordenada por umbral.
  final List<LevelInfo> levels;
  final Economy economy;
  final RiverMap riverMap;
  final List<GuardianAction> guardianActions;

  /// Crédito de fotos e información del periódico.
  final String credit;
  final List<String> welcomeFacts;
  final List<LibraryStory> stories;
  final GameDecks decks;

  /// Línea base de cada sensor, por id de sector.
  final Map<String, SensorBaseline> sensors;

  // ───── Búsquedas ─────

  Place? placeById(String id) {
    for (final p in places) {
      if (p.id == id) return p;
    }
    return null;
  }

  Place? placeByTotem(int totem) {
    for (final p in places) {
      if (p.totem == totem) return p;
    }
    return null;
  }

  List<Place> placesInZone(Zone zone) =>
      places.where((p) => p.zone == zone).toList();

  /// Número de parada del sector dentro de su zona (1, 2, …).
  int stopNumber(Place place) =>
      placesInZone(place.zone).indexWhere((p) => p.id == place.id) + 1;

  GameInfo? gameById(GameId id) {
    for (final g in games) {
      if (g.id == id) return g;
    }
    return null;
  }

  HatInfo? hatById(String? id) => _byId(hats, id);
  BannerInfo? bannerById(String? id) => _byId(banners, id);

  static ShopItem? _byId(List<ShopItem> items, String? id) {
    for (final i in items) {
      if (i.id == id) return i;
    }
    return null;
  }

  LevelProgress levelFor(int gotitas) => LevelProgress.of(gotitas, levels);
}
