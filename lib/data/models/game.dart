import 'package:meta/meta.dart';

import 'place.dart';

/// Los 9 minijuegos. Cada uno tiene su código (vista + ViewModel); su ficha
/// de catálogo (título, recompensa, desbloqueo) vive en Firestore
/// (`games/{id}`).
enum GameId {
  rescata,
  quiz,
  detective,
  palabras,
  camino,
  guardianes,
  mitos,
  recicla,
  rompecabezas;

  static GameId? fromName(Object? name) => GameId.values.asNameMap()[name];
}

/// Cómo se desbloquea un minijuego extra. Basta con cumplir UNA condición:
/// llegar al [level], escanear un tótem de la [zone] o haber escaneado
/// [scans] tótems en total. Sin condiciones = abierto desde el inicio.
@immutable
class UnlockRule {
  const UnlockRule({this.level, this.zone, this.scans});
  const UnlockRule.open() : level = null, zone = null, scans = null;

  final int? level;
  final Zone? zone;
  final int? scans;

  bool get isOpen => level == null && zone == null && scans == null;

  /// Texto para la tarjeta bloqueada: "Nivel 2 o escanea un tótem del Centro".
  String get label {
    final parts = <String>[
      if (level != null) 'Llega al Nivel $level',
      if (zone != null)
        'escanea un tótem ${zone == Zone.centro ? 'del Centro' : 'de la ${zone!.label}'}',
      if (scans != null) 'escanea $scans tótems',
    ];
    if (parts.isEmpty) return '';
    final text = parts.join(' o ');
    return text[0].toUpperCase() + text.substring(1);
  }
}

/// Ficha de catálogo de un minijuego.
@immutable
class GameInfo {
  const GameInfo({
    required this.id,
    required this.title,
    required this.description,
    required this.easy,
    required this.reward,
    required this.cta,
    this.unlock = const UnlockRule.open(),
    this.isNew = false,
  });

  final GameId id;
  final String title;
  final String description;
  final bool easy;

  /// Gotitas por ganarlo la primera vez.
  final int reward;

  /// Texto del botón de la tarjeta ("¡Jugar!").
  final String cta;
  final UnlockRule unlock;
  final bool isNew;

  String get difficulty => easy ? 'Fácil' : 'Media';
}
