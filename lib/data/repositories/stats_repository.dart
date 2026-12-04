import '../models/game.dart';
import '../remote/stats_remote.dart';

/// Contadores globales anónimos (`sectorStats`, `gameStats`).
abstract interface class StatsRepository {
  Future<void> sectorVisit(String placeId);
  Future<void> sectorQuizFirstTry(String placeId);
  Future<void> gamePlayed(GameId id, {required bool won});
}

class FirestoreStatsRepository implements StatsRepository {
  FirestoreStatsRepository(this._remote);

  final StatsRemote _remote;

  @override
  Future<void> sectorVisit(String placeId) => _remote.sectorVisit(placeId);

  @override
  Future<void> sectorQuizFirstTry(String placeId) =>
      _remote.sectorQuizFirstTry(placeId);

  @override
  Future<void> gamePlayed(GameId id, {required bool won}) =>
      _remote.gamePlayed(id.name, won: won);
}

/// Contadores en memoria (tests).
class InMemoryStatsRepository implements StatsRepository {
  final sectorVisits = <String, int>{};
  final quizFirstTries = <String, int>{};
  final gamePlays = <GameId, int>{};
  final gameWins = <GameId, int>{};

  @override
  Future<void> sectorVisit(String placeId) async =>
      sectorVisits.update(placeId, (v) => v + 1, ifAbsent: () => 1);

  @override
  Future<void> sectorQuizFirstTry(String placeId) async =>
      quizFirstTries.update(placeId, (v) => v + 1, ifAbsent: () => 1);

  @override
  Future<void> gamePlayed(GameId id, {required bool won}) async {
    gamePlays.update(id, (v) => v + 1, ifAbsent: () => 1);
    if (won) gameWins.update(id, (v) => v + 1, ifAbsent: () => 1);
  }
}
