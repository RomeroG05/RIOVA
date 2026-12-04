import 'package:meta/meta.dart';

import 'place.dart';

/// Qué mide una medalla. Las medallas se ganan ÚNICAMENTE subiendo de nivel o
/// escaneando los QR de los tótems del recorrido.
enum MedalKind {
  /// Tótems escaneados en total ([MedalRule.target], o todos si es `null`).
  scans,

  /// Todos los tótems de una zona.
  zone,

  /// Todos los tótems de un río.
  river,

  /// Un tótem concreto ([MedalRule.placeId]).
  place,

  /// Llegar al nivel [MedalRule.target].
  level,
}

/// Regla declarativa de desbloqueo (se guarda en Firestore). La evalúa el
/// ViewModel con el contenido y el avance del explorador.
@immutable
class MedalRule {
  const MedalRule({
    required this.kind,
    this.target,
    this.zone,
    this.river,
    this.placeId,
  });

  final MedalKind kind;

  /// Meta numérica (`scans`, `level`). `null` en `scans` = todos los tótems.
  final int? target;
  final Zone? zone;
  final River? river;
  final String? placeId;
}

@immutable
class Medal {
  const Medal({
    required this.id,
    required this.title,
    required this.howTo,
    required this.secret,
    required this.rule,
  });

  final String id;
  final String title;
  final String howTo;

  /// "El secreto de su poder": dato que se revela al inspeccionarla.
  final String secret;
  final MedalRule rule;

  /// `true` = medalla de nivel; `false` = medalla de tótems QR.
  bool get byLevel => rule.kind == MedalKind.level;
}
