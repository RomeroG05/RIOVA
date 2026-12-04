import 'package:cloud_firestore/cloud_firestore.dart';

/// Contadores globales y anónimos (`sectorStats/{placeId}`,
/// `gameStats/{gameId}`). Las reglas solo permiten sumar de a 1.
class StatsRemote {
  StatsRemote(this._db);

  final FirebaseFirestore _db;

  Future<void> _increment(String col, String id, Map<String, bool> fields) =>
      _db.collection(col).doc(id).set({
        for (final MapEntry(:key, :value) in fields.entries)
          if (value) key: FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  Future<void> sectorVisit(String placeId) =>
      _increment('sectorStats', placeId, {'visits': true});

  Future<void> sectorQuizFirstTry(String placeId) =>
      _increment('sectorStats', placeId, {'quizFirstTry': true});

  Future<void> gamePlayed(String gameId, {required bool won}) =>
      _increment('gameStats', gameId, {'plays': true, 'wins': won});
}
