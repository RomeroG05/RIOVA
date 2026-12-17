import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/app_content.dart';
import '../data/models/catalog.dart';
import '../data/models/explorer.dart';
import '../data/models/game.dart';
import '../data/models/level.dart';
import '../data/models/medal.dart';
import '../data/models/place.dart';
import 'content_view_model.dart';
import 'providers.dart';
import 'rules/day_key.dart';
import 'rules/progress_rules.dart';

/// Estado inmutable del explorador que observan las vistas.
@immutable
class ExplorerState {
  const ExplorerState({
    required this.profile,
    required this.progress,
    required this.content,
  });

  final ExplorerProfile? profile;
  final ExplorerProgress progress;

  /// Contenido con el que se calculan nivel, medallas y desbloqueos.
  final AppContent content;

  LevelProgress get level => content.levelFor(progress.gotitas);
  int get streak => currentStreak(progress.activeDays, DateTime.now());
  int get unlockedMedals => content.unlockedMedalCount(progress);

  bool isGameUnlocked(GameInfo game) => content.gameUnlocked(game, progress);
  int get unlockedGameCount => content.unlockedGames(progress).length;

  /// Avance hacia una medalla: (actual, meta).
  (int, int) medalProgress(Medal m) => content.medalProgress(m, progress);
  bool medalUnlocked(Medal m) => content.medalUnlocked(m, progress);

  /// Si ya se cumplió la misión de hoy.
  bool get missionDoneToday =>
      progress.missionCompleted == dayKey(DateTime.now());

  /// Los 7 días de esta semana (lunes a domingo) para el calendario de racha.
  List<WeekDay> get week {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = startOfWeek(today);
    return [
      for (var i = 0; i < 7; i++)
        WeekDay(
          DateTime(monday.year, monday.month, monday.day + i),
          today: today,
          active: progress.activeDays.contains(
            dayKey(DateTime(monday.year, monday.month, monday.day + i)),
          ),
        ),
    ];
  }

  ExplorerState copyWith({
    ExplorerProfile? profile,
    ExplorerProgress? progress,
    AppContent? content,
  }) => ExplorerState(
    profile: profile ?? this.profile,
    progress: progress ?? this.progress,
    content: content ?? this.content,
  );
}

/// Un día del calendario semanal de racha.
@immutable
class WeekDay {
  WeekDay(this.date, {required DateTime today, required this.active})
    : isToday = date == today,
      isFuture = date.isAfter(today);

  final DateTime date;
  final bool active;
  final bool isToday;
  final bool isFuture;
}

/// Resultado de una acción que otorga gotitas. La vista lo usa para mostrar
/// la celebración adecuada (subida de nivel, medallas nuevas).
@immutable
class RewardOutcome {
  const RewardOutcome({
    this.gotitas = 0,
    this.levelUp,
    this.newMedals = const [],
    this.newGames = const [],
    this.newHats = const [],
    this.newBanners = const [],
    this.missionBonus = 0,
  });

  final int gotitas;
  final LevelInfo? levelUp;
  final List<Medal> newMedals;

  /// Minijuegos extra que se desbloquearon con esta recompensa.
  final List<GameInfo> newGames;

  /// Sombreros que se pueden comprar desde este nuevo nivel.
  final List<HatInfo> newHats;

  /// Banners que se pueden comprar desde este nuevo nivel.
  final List<BannerInfo> newBanners;
  final int missionBonus;

  int get total => gotitas + missionBonus;
  bool get isEmpty =>
      total == 0 && levelUp == null && newMedals.isEmpty && newGames.isEmpty;
}

/// Resultado de comprar algo en la tienda (sombrero o banner).
enum Purchase { bought, notEnough, alreadyOwned, levelLocked }

/// ViewModel del explorador: TODA la lógica de gotitas, niveles, medallas,
/// racha, misión del día, tienda y registro de visitas/partidas.
///
/// Las acciones actualizan el estado al instante y guardan en Firestore sin
/// esperar a la red (Firestore las encola si no hay conexión).
class ExplorerViewModel extends AsyncNotifier<ExplorerState> {
  ExplorerState get _s => state.requireValue;
  AppContent get _content => _s.content;
  Economy get _economy => _content.economy;

  @override
  Future<ExplorerState> build() async {
    // Espera a que haya contenido (y se reintenta si el contenido se
    // recupera de un error); los cambios posteriores llegan por `listen`.
    await ref.watch(contentProvider.selectAsync((_) => true));
    final content = ref.read(contentProvider).requireValue;
    final saved = await ref.watch(explorerRepositoryProvider).load();
    // El contenido puede cambiar en Firestore mientras se usa la app.
    ref.listen(contentProvider, (_, next) {
      final fresh = next.value;
      final current = state.value;
      if (fresh == null || current == null) return;
      state = AsyncData(
        current.copyWith(
          content: fresh,
          progress: fresh.withKnownPlaces(current.progress),
        ),
      );
    });
    final initial = ExplorerState(
      profile: saved.profile,
      progress: content.withKnownPlaces(saved.progress),
      content: content,
    );
    // Si venía del almacenamiento antiguo del teléfono, queda en la nube.
    if (saved.fromLegacy) _persist(initial);
    return initial;
  }

  String get _today => dayKey(DateTime.now());

  void _set(ExplorerState next) {
    state = AsyncData(next);
    _persist(next);
  }

  void _persist(ExplorerState s) => _fireAndForget(
    ref.read(explorerRepositoryProvider).save(s.profile, s.progress, s.level),
  );

  void _fireAndForget(Future<void> write) => unawaited(
    write.catchError(
      (Object e) => debugPrint('[RÍOVA] Escritura pendiente/fallida: $e'),
    ),
  );

  Future<void> createProfile(ExplorerProfile profile) async {
    _set(_s.copyWith(profile: profile));
    markActiveToday();
  }

  Future<void> updateAvatar(ExplorerAvatar avatar) async {
    final profile = _s.profile;
    if (profile == null) return;
    _set(_s.copyWith(profile: profile.copyWith(avatar: avatar)));
  }

  /// Registra el día de hoy como activo (racha). Idempotente.
  void markActiveToday() {
    final p = _s.progress;
    if (p.activeDays.contains(_today)) return;
    _commit(_withActivity(p));
  }

  ExplorerProgress _withActivity(ExplorerProgress p) {
    final days = {...p.activeDays, _today};
    // Solo se guardan los últimos 60 días: suficiente para racha y semana.
    final cutoff = dayKey(DateTime.now().subtract(const Duration(days: 60)));
    days.removeWhere((d) => d.compareTo(cutoff) < 0);
    final streak = currentStreak(days, DateTime.now());
    return p.copyWith(
      activeDays: days,
      bestStreak: math.max(p.bestStreak, streak),
    );
  }

  void _commit(ExplorerProgress next) => _set(_s.copyWith(progress: next));

  RewardOutcome _reward(
    ExplorerProgress next, {
    required int earned,
    int missionBonus = 0,
  }) {
    final c = _content;
    final before = _s.progress;
    final beforeLevel = c.levelOf(before);
    next = _withActivity(
      next.copyWith(gotitas: before.gotitas + earned + missionBonus),
    );
    final afterLevel = c.levelFor(next.gotitas);
    final newMedals = c.medals
        .where((m) => !c.medalUnlocked(m, before) && c.medalUnlocked(m, next))
        .toList(growable: false);
    final newGames = c.games
        .where((g) => !c.gameUnlocked(g, before) && c.gameUnlocked(g, next))
        .toList(growable: false);
    final newHats = c.hats
        .where(
          (h) => !h.availableAt(beforeLevel) && h.availableAt(afterLevel.level),
        )
        .toList(growable: false);
    final newBanners = c.banners
        .where(
          (b) => !b.availableAt(beforeLevel) && b.availableAt(afterLevel.level),
        )
        .toList(growable: false);
    _commit(next);
    return RewardOutcome(
      gotitas: earned,
      missionBonus: missionBonus,
      levelUp: afterLevel.level > beforeLevel ? afterLevel.current : null,
      newMedals: newMedals,
      newGames: newGames,
      newHats: newHats,
      newBanners: newBanners,
    );
  }

  /// Visita validada con el QR del tótem (solo la primera vez).
  RewardOutcome registerVisit(Place place) {
    final p = _s.progress;
    if (p.visited.contains(place.id)) return const RewardOutcome();
    _fireAndForget(ref.read(explorerRepositoryProvider).recordVisit(place));
    _fireAndForget(ref.read(statsRepositoryProvider).sectorVisit(place.id));
    return _reward(
      p.copyWith(visited: {...p.visited, place.id}),
      earned: _economy.visit,
    );
  }

  RewardOutcome completeGame(
    GameId id, {
    required bool won,
    int score = 0,
    int stars = 0,
  }) {
    final p = _s.progress;
    final best = Map<String, int>.of(p.bestScores);
    best[id.name] = math.max(best[id.name] ?? 0, score);
    final bestStars = Map<String, int>.of(p.bestStars);
    if (won && stars > 0) {
      bestStars[id.name] = math.max(bestStars[id.name] ?? 0, stars);
    }
    _fireAndForget(
      ref
          .read(explorerRepositoryProvider)
          .recordGame(id, won: won, score: score),
    );
    _fireAndForget(ref.read(statsRepositoryProvider).gamePlayed(id, won: won));
    if (!won) {
      _commit(_withActivity(p.copyWith(bestScores: best)));
      return const RewardOutcome();
    }
    final firstTime = !p.completedGames.contains(id.name);
    // Repetir un juego ya ganado da poco y con tope diario.
    final replayedToday = p.replayDay == _today ? p.replayEarned : 0;
    final replay = firstTime
        ? 0
        : math.max(
            0,
            math.min(_economy.replay, _economy.replayDailyCap - replayedToday),
          );
    final earned = firstTime ? (_content.gameById(id)?.reward ?? 0) : replay;

    var bonus = 0;
    var missionCompleted = p.missionCompleted;
    final mission = _content.missionFor(DateTime.now(), p);
    if (p.missionAccepted == _today &&
        p.missionCompleted != _today &&
        mission.game == id) {
      bonus = mission.reward;
      missionCompleted = _today;
    }
    return _reward(
      p.copyWith(
        completedGames: {...p.completedGames, id.name},
        bestScores: best,
        bestStars: bestStars,
        missionCompleted: missionCompleted,
        replayDay: firstTime ? null : _today,
        replayEarned: firstTime ? null : replayedToday + replay,
      ),
      earned: earned,
      missionBonus: bonus,
    );
  }

  /// Pregunta de repaso de un lugar (una vez): más si acierta a la primera.
  RewardOutcome answerQuiz(Place place, {required bool firstTry}) {
    final p = _s.progress;
    if (p.quizzes.contains(place.id)) return const RewardOutcome();
    if (firstTry) {
      _fireAndForget(
        ref.read(statsRepositoryProvider).sectorQuizFirstTry(place.id),
      );
    }
    return _reward(
      p.copyWith(quizzes: {...p.quizzes, place.id}),
      earned: firstTry ? _economy.quizFirstTry : _economy.quizRetry,
    );
  }

  /// Lista "¡Sé Guardián del Río!" completa: una vez por lugar.
  RewardOutcome completeChecklist(Place place) {
    final p = _s.progress;
    if (p.checklists.contains(place.id)) return const RewardOutcome();
    return _reward(
      p.copyWith(checklists: {...p.checklists, place.id}),
      earned: _economy.checklist,
    );
  }

  void acceptMission() {
    final p = _s.progress;
    if (p.missionAccepted == _today) return;
    _commit(_withActivity(p.copyWith(missionAccepted: _today)));
  }

  /// Compra un sombrero con gotitas DISPONIBLES y se lo pone. No cambia las
  /// gotitas ganadas (XP), así que nunca baja el nivel.
  Purchase buyHat(HatInfo hat) {
    final p = _s.progress;
    if (p.ownedHats.contains(hat.id)) return Purchase.alreadyOwned;
    if (!hat.availableAt(_content.levelOf(p))) return Purchase.levelLocked;
    if (p.wallet < hat.price) return Purchase.notEnough;
    _commit(
      p.copyWith(
        spent: p.spent + hat.price,
        ownedHats: {...p.ownedHats, hat.id},
        equippedHat: hat.id,
      ),
    );
    return Purchase.bought;
  }

  /// Se pone un sombrero comprado, o se lo quita con `null`.
  void equipHat(String? hatId) {
    final p = _s.progress;
    if (hatId != null && !p.ownedHats.contains(hatId)) return;
    if (p.equippedHat == hatId) return;
    _commit(p.copyWith(equippedHat: hatId));
  }

  /// Compra un banner para la tarjeta del perfil y lo equipa. Misma lógica
  /// que los sombreros: nivel mínimo + gotitas disponibles.
  Purchase buyBanner(BannerInfo banner) {
    final p = _s.progress;
    if (p.ownedBanners.contains(banner.id)) return Purchase.alreadyOwned;
    if (!banner.availableAt(_content.levelOf(p))) return Purchase.levelLocked;
    if (p.wallet < banner.price) return Purchase.notEnough;
    _commit(
      p.copyWith(
        spent: p.spent + banner.price,
        ownedBanners: {...p.ownedBanners, banner.id},
        equippedBanner: banner.id,
      ),
    );
    return Purchase.bought;
  }

  /// Equipa un banner comprado, o vuelve al original con `null`.
  void equipBanner(String? bannerId) {
    final p = _s.progress;
    if (bannerId != null && !p.ownedBanners.contains(bannerId)) return;
    if (p.equippedBanner == bannerId) return;
    _commit(p.copyWith(equippedBanner: bannerId));
  }

  /// "Reiniciar aventura": borra al explorador en la nube y empieza con una
  /// identidad anónima nueva.
  Future<void> reset() async {
    final content = _content;
    state = AsyncData(
      ExplorerState(
        profile: null,
        progress: const ExplorerProgress(),
        content: content,
      ),
    );
    try {
      await ref.read(explorerRepositoryProvider).reset();
    } catch (e) {
      debugPrint('[RÍOVA] No se pudo borrar en la nube: $e');
    }
  }
}

final explorerProvider =
    AsyncNotifierProvider<ExplorerViewModel, ExplorerState>(
      ExplorerViewModel.new,
    );

/// El explorador ya cargado. Solo para pantallas detrás de la puerta de carga
/// de `app.dart`.
final explorerStateProvider = Provider<ExplorerState>(
  (ref) => ref.watch(explorerProvider).requireValue,
);

/// Misión del día y su estado para la tarjeta de Inicio.
@immutable
class MissionStatus {
  const MissionStatus({
    required this.mission,
    required this.gameTitle,
    required this.accepted,
    required this.done,
  });

  final DailyMission mission;
  final String gameTitle;
  final bool accepted;
  final bool done;
}

final todayMissionProvider = Provider<MissionStatus>((ref) {
  final s = ref.watch(explorerStateProvider);
  final today = dayKey(DateTime.now());
  final mission = s.content.missionFor(DateTime.now(), s.progress);
  return MissionStatus(
    mission: mission,
    gameTitle: s.content.gameById(mission.game)?.title ?? '',
    accepted: s.progress.missionAccepted == today,
    done: s.progress.missionCompleted == today,
  );
});
