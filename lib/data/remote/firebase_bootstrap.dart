import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../firebase_options.dart';

/// Arranque de Firebase (proyecto `appriova`).
abstract final class FirebaseBootstrap {
  static Future<void> init() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Caché persistente: después del primer arranque con internet, la app
    // sigue funcionando sin conexión y las escrituras se envían al volver.
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }
}

/// Convierte los `Timestamp` de un documento en [DateTime] (los codecs solo
/// trabajan con tipos de Dart).
Map<String, Object?> plainData(Map<String, dynamic> data) =>
    data.map((k, v) => MapEntry(k, _plain(v)));

Object? _plain(Object? v) => switch (v) {
  Timestamp() => v.toDate(),
  Map() => v.map((k, x) => MapEntry(k as String, _plain(x))),
  List() => v.map(_plain).toList(),
  _ => v,
};
