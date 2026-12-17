import 'package:meta/meta.dart';

/// Contenido propio de cada minijuego (`gameDecks/{gameId}` en Firestore).
/// Las reglas del juego viven en su ViewModel; aquí solo están los datos.

/// Tarjeta de "Mitos y Verdades".
@immutable
class MythCard {
  const MythCard(this.emoji, this.text, this.isTrue, this.why);
  final String emoji;
  final String text;
  final bool isTrue;
  final String why;
}

/// Tachos de "Recicla en la Orilla" (los colores los pone la vista).
enum WasteBin {
  organico('Orgánicos', '🍂'),
  plastico('Plásticos', '🥤'),
  papel('Papel y cartón', '📦'),
  vidrio('Vidrio', '🍾');

  const WasteBin(this.label, this.emoji);
  final String label;
  final String emoji;
}

/// Residuo de "Recicla en la Orilla".
@immutable
class Waste {
  const Waste(this.emoji, this.name, this.bin);
  final String emoji;
  final String name;
  final WasteBin bin;
}

/// Herramienta que desbloquea una pista del "Detective de Inundaciones".
enum ClueTool {
  sauces('Plantar Sauces Ribereños'),
  escombros('Retirar Escombros'),
  canal('Canal de Alivio');

  const ClueTool(this.label);
  final String label;
}

/// Pista del "Detective de Inundaciones".
@immutable
class DetectiveClue {
  const DetectiveClue({
    required this.spot,
    required this.title,
    required this.tag,
    required this.question,
    required this.options,
    required this.answer,
    required this.praise,
    required this.tool,
    required this.x,
    required this.y,
  });

  final String spot;
  final String title;
  final String tag;
  final String question;
  final List<String> options;
  final int answer;
  final String praise;
  final ClueTool tool;

  /// Posición del punto en la escena (fracciones 0–1).
  final double x;
  final double y;
}

/// Especie de "Guardianes de la Naturaleza" (juego de memoria).
@immutable
class NatureCard {
  const NatureCard(this.emoji, this.name, this.fact);
  final String emoji;
  final String name;
  final String fact;
}

/// Todo el contenido de los minijuegos.
@immutable
class GameDecks {
  const GameDecks({
    required this.myths,
    required this.wastes,
    required this.clues,
    required this.nature,
    required this.wordSets,
    required this.rescueTrash,
    required this.rescueAnimals,
  });

  final List<MythCard> myths;
  final List<Waste> wastes;
  final List<DetectiveClue> clues;
  final List<NatureCard> nature;

  /// Listas de palabras de la sopa de letras (cada partida usa una).
  final List<List<String>> wordSets;

  /// Emojis de basura y de animales de "Rescata el Río".
  final List<String> rescueTrash;
  final List<String> rescueAnimals;
}
