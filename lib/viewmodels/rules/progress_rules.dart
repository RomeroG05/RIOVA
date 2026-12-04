import 'dart:math' as math;

import '../../data/models/app_content.dart';
import '../../data/models/catalog.dart';
import '../../data/models/explorer.dart';
import '../../data/models/game.dart';
import '../../data/models/medal.dart';
import '../../data/models/place.dart';

/// Reglas de negocio del avance del explorador. Son funciones puras: reciben
/// el contenido (de Firestore) y el avance, y no tocan la red ni la vista.
extension ProgressRules on AppContent {
  /// Tótems escaneados (sectores registrados con QR que existen hoy).
  int scannedCount(ExplorerProgress p) =>
      places.where((pl) => p.visited.contains(pl.id)).length;

  int _scannedWhere(ExplorerProgress p, bool Function(Place) test) =>
      places.where((pl) => test(pl) && p.visited.contains(pl.id)).length;

  int _countWhere(bool Function(Place) test) => places.where(test).length;

  int levelOf(ExplorerProgress p) => levelFor(p.gotitas).level;

  // ───── Minijuegos ─────

  bool unlockMet(UnlockRule rule, ExplorerProgress p) {
    if (rule.isOpen) return true;
    if (rule.level != null && levelOf(p) >= rule.level!) return true;
    if (rule.scans != null && scannedCount(p) >= rule.scans!) return true;
    if (rule.zone != null &&
        places.any((pl) => pl.zone == rule.zone && p.visited.contains(pl.id))) {
      return true;
    }
    return false;
  }

  /// Abierto si cumple su regla o si ya se había ganado antes (no se le
  /// quita a nadie un juego que ya conocía).
  bool gameUnlocked(GameInfo game, ExplorerProgress p) =>
      unlockMet(game.unlock, p) || p.completedGames.contains(game.id.name);

  List<GameInfo> unlockedGames(ExplorerProgress p) =>
      games.where((g) => gameUnlocked(g, p)).toList();

  // ───── Medallas ─────

  /// (actual, meta) de una medalla a partir del avance.
  (int, int) medalProgress(Medal m, ExplorerProgress p) {
    final rule = m.rule;
    return switch (rule.kind) {
      MedalKind.scans => () {
        final goal = rule.target ?? places.length;
        return (math.min(scannedCount(p), goal), goal);
      }(),
      MedalKind.zone => (
        _scannedWhere(p, (pl) => pl.zone == rule.zone),
        _countWhere((pl) => pl.zone == rule.zone),
      ),
      MedalKind.river => (
        _scannedWhere(p, (pl) => pl.river == rule.river),
        _countWhere((pl) => pl.river == rule.river),
      ),
      MedalKind.place => (p.visited.contains(rule.placeId) ? 1 : 0, 1),
      MedalKind.level => (
        math.min(levelOf(p), rule.target!),
        rule.target!,
      ),
    };
  }

  bool medalUnlocked(Medal m, ExplorerProgress p) {
    final (cur, goal) = medalProgress(m, p);
    return cur >= goal;
  }

  int unlockedMedalCount(ExplorerProgress p) =>
      medals.where((m) => medalUnlocked(m, p)).length;

  // ───── Misión del día ─────

  /// La misión del día rota de forma determinista entre los juegos que el
  /// explorador ya tiene desbloqueados.
  DailyMission missionFor(DateTime day, ExplorerProgress p) {
    final available = missions.where((m) {
      final game = gameById(m.game);
      return game != null && gameUnlocked(game, p);
    }).toList();
    final pool = available.isEmpty ? missions : available;
    final dayOfYear = DateTime(
      day.year,
      day.month,
      day.day,
    ).difference(DateTime(day.year)).inDays;
    return pool[dayOfYear % pool.length];
  }

  // ───── Tótems QR ─────

  /// Interpreta el contenido de un QR o un código escrito a mano.
  /// Acepta `riova://totem/04`, `RIOVA-T04`, `T04`, `T4` o `04`.
  Place? placeFromCode(String raw) {
    final text = raw.trim().toUpperCase();
    final match = RegExp(
      r'(?:RIOVA://TOTEM/|RIOVA-?)?T?0*(\d{1,2})$',
    ).firstMatch(text);
    if (match == null) return null;
    return placeByTotem(int.parse(match.group(1)!));
  }

  /// Descarta sectores que ya no existen (versiones anteriores de la app o
  /// sectores retirados en Firestore), para que los contadores "x de 13" no
  /// se pasen de la cuenta.
  ExplorerProgress withKnownPlaces(ExplorerProgress p) {
    final known = {for (final place in places) place.id};
    Set<String> keep(Set<String> ids) => ids.where(known.contains).toSet();
    return p.copyWith(
      visited: keep(p.visited),
      quizzes: keep(p.quizzes),
      checklists: keep(p.checklists),
    );
  }
}
