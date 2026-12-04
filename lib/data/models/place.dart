import 'package:latlong2/latlong.dart';
import 'package:meta/meta.dart';

import 'scene_spec.dart';

/// Ríos de Loja. Los colores e íconos los decide la vista
/// (`core/presentation/content_style.dart`).
enum River {
  malacatos('Río Malacatos', 'Malacatos', 'Oeste'),
  zamora('Río Zamora', 'Zamora', 'Este');

  const River(this.label, this.shortLabel, this.side);
  final String label;
  final String shortLabel;
  final String side;
}

enum Zone {
  sur('Zona Sur', 'Inicio', 'Cabecera y Nacientes'),
  centro('Centro', 'Corazón', 'Casco Urbano'),
  norte('Zona Norte', 'Ruta Natural', 'Parque Jipiro & Sauces');

  const Zone(this.label, this.nickname, this.longLabel);
  final String label;
  final String nickname;
  final String longLabel;
}

/// Tipo de problema del río: define título y consejo (el ícono y el color
/// los pone la vista).
enum ProblemKind {
  contaminacion(
    'Contaminación',
    'Usa los basureros y nunca tires nada al río.',
  ),
  basura(
    'Basura y escombros',
    'Lleva tu basura a casa si no hay basurero cerca.',
  ),
  inundacion(
    'Inundaciones',
    'Aléjate de la orilla cuando llueve fuerte.',
  ),
  erosion(
    'Erosión',
    'Cuida los árboles de la orilla: sus raíces sujetan la tierra.',
  ),
  abandono(
    'Espacios abandonados',
    'Usa y cuida los parques: un lugar querido se mantiene vivo.',
  ),
  inseguridad(
    'Inseguridad',
    'Pasea por el río de día y siempre acompañado.',
  ),
  olores(
    'Malos olores',
    'Avisa a un adulto si ves tuberías vertiendo agua sucia al río.',
  ),
  muros(
    'Río encerrado',
    'Los ríos necesitan espacio y orillas verdes, no solo muros.',
  );

  const ProblemKind(this.title, this.help);
  final String title;
  final String help;
}

@immutable
class RiverProblem {
  const RiverProblem({
    required this.kind,
    required this.summary,
    required this.detail,
  });

  final ProblemKind kind;
  final String summary;
  final String detail;

  String get title => kind.title;
  String get help => kind.help;
}

@immutable
class TimelineStep {
  const TimelineStep(this.title, this.text);
  final String title;
  final String text;
}

@immutable
class Species {
  const Species({
    required this.name,
    required this.emoji,
    required this.tag,
    required this.text,
    this.isFauna = false,
  });

  final String name;
  final String emoji;
  final String tag;
  final String text;
  final bool isFauna;
}

@immutable
class QuizQuestion {
  const QuizQuestion({
    required this.question,
    required this.options,
    required this.answer,
    this.explanation = '',
  });

  final String question;
  final List<String> options;
  final int answer;
  final String explanation;
}

/// Foto real del sector (tomada del periódico del Taller de Proyectos
/// Urbano Arquitectónicos II, enero 2026). El archivo va en los assets de la
/// app; Firestore guarda su ruta y el pie de foto.
@immutable
class PlacePhoto {
  const PlacePhoto(this.asset, this.caption, {this.drawing = false});
  final String asset;
  final String caption;

  /// `true` para ilustraciones, collages o cómics (no son fotografías).
  final bool drawing;
}

/// Testimonio de un vecino recogido en el periódico.
@immutable
class Voice {
  const Voice(this.who, this.quote);
  final String who;
  final String quote;
}

/// Un sector fluvial: punto real del mapa + tótem QR + ficha educativa.
@immutable
class Place {
  const Place({
    required this.id,
    required this.name,
    required this.shortName,
    required this.zone,
    required this.river,
    required this.position,
    required this.totem,
    required this.tagline,
    required this.description,
    required this.fact,
    required this.factTags,
    required this.quiz,
    required this.scene,
    required this.code,
    required this.headline,
    required this.story,
    required this.photos,
    required this.voices,
    required this.problems,
    required this.timeline,
    required this.species,
    this.landmark = false,
  });

  final String id;
  final String name;
  final String shortName;
  final Zone zone;
  final River river;
  final LatLng position;

  /// Número del tótem físico (aparece en el código QR: `riova://totem/04`).
  final int totem;
  final String tagline;
  final String description;
  final String fact;
  final List<String> factTags;
  final QuizQuestion quiz;
  final SceneSpec scene;
  final bool landmark;

  /// Código del sector en el periódico (A1…A4, B1…B3, C1…C6).
  final String code;

  /// Titular del periódico para este sector.
  final String headline;

  /// Relato del sector (párrafos cortos).
  final List<String> story;
  final List<PlacePhoto> photos;
  final List<Voice> voices;
  final List<RiverProblem> problems;
  final List<TimelineStep> timeline;
  final List<Species> species;

  PlacePhoto get cover => photos.first;

  String get totemCode => 'T${totem.toString().padLeft(2, '0')}';
  String get qrPayload => 'riova://totem/${totem.toString().padLeft(2, '0')}';
}
