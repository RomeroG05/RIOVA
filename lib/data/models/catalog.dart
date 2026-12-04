import 'package:meta/meta.dart';

import 'game.dart';

/// Misión del día: ganar un minijuego concreto da un bono.
@immutable
class DailyMission {
  const DailyMission({
    required this.title,
    required this.description,
    required this.game,
    required this.reward,
    this.emoji = '🌊',
  });

  final String title;
  final String description;
  final GameId game;
  final int reward;
  final String emoji;
}

/// Artículo de la tienda (sombrero o banner). Se compra con gotitas
/// DISPONIBLES (no baja el nivel) y algunos piden un nivel mínimo. La vista
/// lo dibuja según su [id] (`HatPainter`, `BannerPainter`).
@immutable
class ShopItem {
  const ShopItem({
    required this.id,
    required this.name,
    required this.price,
    required this.description,
    this.minLevel = 1,
  });

  final String id;
  final String name;
  final int price;
  final String description;

  /// Nivel mínimo para poder comprarlo (además de tener las gotitas).
  final int minLevel;

  bool availableAt(int level) => level >= minLevel;
}

/// Sombrero de la tienda (`hats/{id}`).
typedef HatInfo = ShopItem;

/// Banner, fondo de la tarjeta del perfil (`banners/{id}`).
typedef BannerInfo = ShopItem;

/// Economía de gotitas de RÍOVA (`config/economy`): todos los números de
/// recompensas en un solo documento para ajustarlos sin publicar la app.
///
/// Principios del balance:
/// * Ir al río (escanear tótems) es lo que más paga.
/// * Jugar paga poco; repetir paga muy poco y tiene tope diario, para que
///   no se pueda "granjear" gotitas jugando lo mismo una y otra vez.
/// * Las cosas de la tienda cuestan más de lo que da el contenido de una sola
///   vez: para completar la colección hay que volver varios días.
@immutable
class Economy {
  const Economy({
    this.visit = 30,
    this.quizFirstTry = 10,
    this.quizRetry = 3,
    this.checklist = 5,
    this.replay = 5,
    this.replayDailyCap = 40,
    this.missionBonus = 30,
  });

  /// Primer escaneo del tótem QR de un sector.
  final int visit;

  /// Pregunta de repaso de un sector.
  final int quizFirstTry;
  final int quizRetry;

  /// Lista "¡Sé Guardián del Río!" completa (una vez por sector).
  final int checklist;

  /// Repetir un minijuego ya ganado, y máximo diario por repeticiones.
  final int replay;
  final int replayDailyCap;

  /// Bono de la misión del día.
  final int missionBonus;
}
