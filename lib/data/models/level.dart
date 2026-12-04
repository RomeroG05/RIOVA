import 'package:meta/meta.dart';

/// Nivel del explorador: el umbral es el total de gotitas necesario para
/// alcanzarlo. La tabla de niveles vive en Firestore (`levels/{n}`).
@immutable
class LevelInfo {
  const LevelInfo(this.level, this.title, this.threshold);
  final int level;
  final String title;
  final int threshold;
}

/// Posición del explorador dentro de la tabla de niveles.
@immutable
class LevelProgress {
  const LevelProgress({
    required this.current,
    required this.next,
    required this.gotitas,
  });

  final LevelInfo current;
  final LevelInfo? next;
  final int gotitas;

  int get level => current.level;
  bool get isMax => next == null;
  int get intoLevel => gotitas - current.threshold;
  int get levelSpan => (next?.threshold ?? gotitas) - current.threshold;
  int get remaining => isMax ? 0 : next!.threshold - gotitas;
  double get fraction => isMax ? 1 : intoLevel / levelSpan;

  /// [levels] debe venir ordenada por umbral (así la entrega el repositorio).
  factory LevelProgress.of(int gotitas, List<LevelInfo> levels) {
    var index = 0;
    for (var i = 0; i < levels.length; i++) {
      if (gotitas >= levels[i].threshold) index = i;
    }
    return LevelProgress(
      current: levels[index],
      next: index + 1 < levels.length ? levels[index + 1] : null,
      gotitas: gotitas,
    );
  }
}
