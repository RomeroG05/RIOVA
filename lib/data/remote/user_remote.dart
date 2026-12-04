import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;

import 'firebase_bootstrap.dart';

/// Datos de cada explorador: `users/{uid}` y sus subcolecciones `visits` y
/// `games`. Las reglas de Firestore solo dejan a cada teléfono ver lo suyo.
class UserRemote {
  UserRemote(this._db);

  final FirebaseFirestore _db;

  static const users = 'users';

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection(users).doc(uid);

  /// Documento del explorador (`null` si todavía no existe). Sin conexión se
  /// usa la copia de la caché.
  Future<Map<String, Object?>?> load(String uid) async {
    final snap = await _doc(uid).get();
    final data = snap.data();
    return data == null ? null : plainData(data);
  }

  /// Guarda perfil y avance. No hace falta esperar al servidor: Firestore
  /// lo anota en la caché al instante y lo envía cuando hay conexión.
  Future<void> save(
    String uid, {
    required Map<String, Object?>? profile,
    required Map<String, Object?> progress,
    required int level,
    required String levelTitle,
    required int visitedCount,
  }) => _doc(uid).set({
    'profile': profile,
    'progress': progress,
    'level': level,
    'levelTitle': levelTitle,
    'visitedCount': visitedCount,
    'updatedAt': FieldValue.serverTimestamp(),
    'platform': defaultTargetPlatform.name,
  }, SetOptions(merge: true));

  /// Historial de tótems escaneados (`visits/{placeId}`).
  Future<void> addVisit(
    String uid, {
    required String placeId,
    required String code,
    required String name,
  }) => _doc(uid).collection('visits').doc(placeId).set({
    'placeId': placeId,
    'code': code,
    'name': name,
    'at': FieldValue.serverTimestamp(),
  });

  /// Partida terminada de un minijuego (`games/{autoId}`).
  Future<void> addGame(
    String uid, {
    required String game,
    required bool won,
    required int score,
  }) => _doc(uid).collection('games').add({
    'game': game,
    'won': won,
    'score': score,
    'at': FieldValue.serverTimestamp(),
  });

  /// Borra al explorador y su historial ("Reiniciar aventura").
  Future<void> delete(String uid) async {
    final doc = _doc(uid);
    final batch = _db.batch();
    for (final sub in ['visits', 'games']) {
      final docs = await doc.collection(sub).get();
      for (final d in docs.docs) {
        batch.delete(d.reference);
      }
    }
    batch.delete(doc);
    await batch.commit();
  }
}
