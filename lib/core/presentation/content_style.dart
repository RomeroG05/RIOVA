import 'package:material_ui/material_ui.dart';

import '../../data/models/game.dart';
import '../../data/models/game_decks.dart';
import '../../data/models/medal.dart';
import '../../data/models/place.dart';
import '../../data/models/scene_spec.dart';
import '../theme/app_colors.dart';
import '../widgets/chunky_button.dart';

// Aspecto visual del contenido. Los modelos (data/) solo tienen datos; los
// colores, íconos y escenas de cada elemento se deciden aquí, en la capa de
// vista, a partir de su identificador.

extension RiverStyle on River {
  Color get color => switch (this) {
    River.malacatos => AppColors.malacatos,
    River.zamora => AppColors.zamora,
  };
}

extension ZoneStyle on Zone {
  IconData get icon => switch (this) {
    Zone.sur => Icons.flag_rounded,
    Zone.centro => Icons.location_city_rounded,
    Zone.norte => Icons.park_rounded,
  };
}

extension ProblemKindStyle on ProblemKind {
  IconData get icon => switch (this) {
    ProblemKind.contaminacion => Icons.water_drop_outlined,
    ProblemKind.basura => Icons.delete_outline_rounded,
    ProblemKind.inundacion => Icons.thunderstorm_outlined,
    ProblemKind.erosion => Icons.landslide_outlined,
    ProblemKind.abandono => Icons.park_outlined,
    ProblemKind.inseguridad => Icons.nightlight_outlined,
    ProblemKind.olores => Icons.air_rounded,
    ProblemKind.muros => Icons.fence_rounded,
  };

  Color get color => switch (this) {
    ProblemKind.contaminacion => AppColors.red,
    ProblemKind.basura => AppColors.red,
    ProblemKind.inundacion => AppColors.blue,
    ProblemKind.erosion => AppColors.amberInk,
    ProblemKind.abandono => AppColors.greenDeep,
    ProblemKind.inseguridad => AppColors.inkSoft,
    ProblemKind.olores => AppColors.orange,
    ProblemKind.muros => AppColors.blue,
  };
}

extension RiverProblemStyle on RiverProblem {
  IconData get icon => kind.icon;
  Color get color => kind.color;
}

/// Aspecto de la tarjeta de un minijuego.
@immutable
class GameStyle {
  const GameStyle({
    required this.icon,
    required this.ctaIcon,
    required this.tone,
    required this.cardColor,
    required this.scene,
  });

  final IconData icon;
  final IconData ctaIcon;
  final ChunkyTone tone;
  final Color cardColor;
  final SceneSpec scene;

  /// Fondo de la tarjeta: el pastel del diseño de día; en modo oscuro, el
  /// mismo matiz pero oscuro, para que el texto claro se lea bien.
  Color get cardBackground {
    if (!AppColors.dark) return cardColor;
    final hsl = HSLColor.fromColor(cardColor);
    return hsl
        .withSaturation((hsl.saturation * 0.6).clamp(0.18, 0.38))
        .withLightness(0.17)
        .toColor();
  }
}

extension GameIdStyle on GameId {
  GameStyle get style => switch (this) {
    GameId.rescata => const GameStyle(
      icon: Icons.cleaning_services_outlined,
      ctaIcon: Icons.play_circle_outline_rounded,
      tone: ChunkyTone.cyan,
      cardColor: Color(0xFFDDE7F1),
      scene: SceneSpec(willows: 4, seed: 2, erosion: 0.35),
    ),
    GameId.quiz => const GameStyle(
      icon: Icons.quiz_outlined,
      ctaIcon: Icons.question_answer_outlined,
      tone: ChunkyTone.soft,
      cardColor: Color(0xFFD9E3EE),
      scene: SceneSpec.valley,
    ),
    GameId.detective => const GameStyle(
      icon: Icons.manage_search_rounded,
      ctaIcon: Icons.search_rounded,
      tone: ChunkyTone.blue,
      cardColor: Color(0xFFE4EEFC),
      scene: SceneSpec.storm,
    ),
    GameId.palabras => const GameStyle(
      icon: Icons.spellcheck_rounded,
      ctaIcon: Icons.find_in_page_outlined,
      tone: ChunkyTone.red,
      cardColor: Color(0xFFEBDCE1),
      scene: SceneSpec(lake: true, willows: 3, seed: 15),
    ),
    GameId.camino => const GameStyle(
      icon: Icons.alt_route_rounded,
      ctaIcon: Icons.navigation_outlined,
      tone: ChunkyTone.teal,
      cardColor: Color(0xFFD6EEDD),
      scene: SceneSpec(willows: 5, path: true, seed: 8),
    ),
    GameId.guardianes => const GameStyle(
      icon: Icons.forest_outlined,
      ctaIcon: Icons.travel_explore_rounded,
      tone: ChunkyTone.forest,
      cardColor: Color(0xFFE6F0FB),
      scene: SceneSpec.nature,
    ),
    GameId.mitos => const GameStyle(
      icon: Icons.swipe_rounded,
      ctaIcon: Icons.swipe_right_alt_rounded,
      tone: ChunkyTone.blue,
      cardColor: Color(0xFFE3EAFB),
      scene: SceneSpec(willows: 3, seed: 51),
    ),
    GameId.recicla => const GameStyle(
      icon: Icons.recycling_rounded,
      ctaIcon: Icons.pan_tool_alt_outlined,
      tone: ChunkyTone.green,
      cardColor: Color(0xFFDDF1E3),
      scene: SceneSpec(willows: 4, path: true, seed: 57, erosion: 0.2),
    ),
    GameId.rompecabezas => const GameStyle(
      icon: Icons.extension_outlined,
      ctaIcon: Icons.grid_view_rounded,
      tone: ChunkyTone.teal,
      cardColor: Color(0xFFDCEFF3),
      scene: SceneSpec.park,
    ),
  };
}

extension GameInfoStyle on GameInfo {
  GameStyle get style => id.style;
  IconData get icon => style.icon;
  IconData get ctaIcon => style.ctaIcon;
  ChunkyTone get tone => style.tone;
  Color get cardColor => style.cardColor;
  Color get cardBackground => style.cardBackground;
  SceneSpec get scene => style.scene;
}

/// Ícono y degradado de una medalla.
@immutable
class MedalStyle {
  const MedalStyle(this.icon, this.colors);
  final IconData icon;
  final List<Color> colors;
}

extension MedalLook on Medal {
  MedalStyle get style =>
      _medalStyles[id] ??
      switch (rule.kind) {
        MedalKind.level => const MedalStyle(Icons.workspace_premium_rounded, [
          Color(0xFF8DF0AA),
          Color(0xFF2B8A4A),
        ]),
        _ => const MedalStyle(Icons.emoji_events_rounded, [
          Color(0xFF7CD3F7),
          Color(0xFF0B57B8),
        ]),
      };
  IconData get icon => style.icon;
  List<Color> get colors => style.colors;
}

const _medalStyles = <String, MedalStyle>{
  'primera_huella': MedalStyle(Icons.qr_code_scanner_rounded, [
    Color(0xFF5BC8F5),
    Color(0xFF1E88E5),
  ]),
  'guardian_sur': MedalStyle(Icons.flag_rounded, [
    Color(0xFF7CD3F7),
    Color(0xFF0A7FA2),
  ]),
  'corazon_loja': MedalStyle(Icons.location_city_rounded, [
    Color(0xFF6C8CF5),
    Color(0xFF2E3FA8),
  ]),
  'ruta_natural': MedalStyle(Icons.park_rounded, [
    Color(0xFF6BD48B),
    Color(0xFF1F8A47),
  ]),
  'guardian_malacatos': MedalStyle(Icons.waves_rounded, [
    Color(0xFF3F8EE8),
    Color(0xFF0B3F9C),
  ]),
  'explorador_zamora': MedalStyle(Icons.explore_outlined, [
    Color(0xFF48C9A0),
    Color(0xFF137A5C),
  ]),
  'confluencia': MedalStyle(Icons.call_merge_rounded, [
    Color(0xFF12BDEA),
    Color(0xFF4CC371),
  ]),
  'gran_recorrido': MedalStyle(Icons.emoji_events_rounded, [
    Color(0xFFF6CF4E),
    Color(0xFFE08A1E),
  ]),
  'nivel_2': MedalStyle(Icons.spa_rounded, [
    Color(0xFF8DF0AA),
    Color(0xFF2B8A4A),
  ]),
  'nivel_3': MedalStyle(Icons.water_drop_rounded, [
    Color(0xFF7CD3F7),
    Color(0xFF0B57B8),
  ]),
  'nivel_4': MedalStyle(Icons.shield_rounded, [
    Color(0xFF5B8DEF),
    Color(0xFF0B2E6B),
  ]),
  'nivel_5': MedalStyle(Icons.verified_rounded, [
    Color(0xFF48C9A0),
    Color(0xFF00657F),
  ]),
  'nivel_6': MedalStyle(Icons.workspace_premium_rounded, [
    Color(0xFFFF9E80),
    Color(0xFFC8423B),
  ]),
  'nivel_8': MedalStyle(Icons.military_tech_rounded, [
    Color(0xFFF6CF4E),
    Color(0xFF7A4A00),
  ]),
};

extension WasteBinStyle on WasteBin {
  Color get color => switch (this) {
    WasteBin.organico => const Color(0xFF4CC371),
    WasteBin.plastico => const Color(0xFFF6CF4E),
    WasteBin.papel => const Color(0xFF5B8DEF),
    WasteBin.vidrio => const Color(0xFF48C9A0),
  };

  Color get dark => switch (this) {
    WasteBin.organico => const Color(0xFF2B8A4A),
    WasteBin.plastico => const Color(0xFFB8860B),
    WasteBin.papel => const Color(0xFF0B57B8),
    WasteBin.vidrio => const Color(0xFF137A5C),
  };
}

extension ClueToolStyle on ClueTool {
  IconData get icon => switch (this) {
    ClueTool.sauces => Icons.spa_outlined,
    ClueTool.escombros => Icons.delete_sweep_outlined,
    ClueTool.canal => Icons.call_split_rounded,
  };
}
