import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'codecs/content_codec.dart';
import 'firebase_bootstrap.dart';

/// Todas las colecciones de contenido en un instante, y si alguna salió solo
/// de la caché del teléfono (sin confirmar con el servidor).
class ContentSnapshot {
  const ContentSnapshot(this.collections, {required this.fromCache});

  final Map<String, Docs> collections;
  final bool fromCache;
}

/// Lectura en tiempo real del contenido de Cloud Firestore.
class ContentRemote {
  ContentRemote(this._db);

  final FirebaseFirestore _db;

  /// Emite cada vez que cambia cualquier colección de contenido (también
  /// cuando el equipo la edita en la consola). Emite la primera vez cuando
  /// todas las colecciones respondieron al menos una vez.
  Stream<ContentSnapshot> watch() {
    final latest = <String, QuerySnapshot<Map<String, dynamic>>>{};
    final subs = <StreamSubscription<Object?>>[];
    late final StreamController<ContentSnapshot> controller;

    void emit() {
      if (latest.length < ContentCol.all.length) return;
      controller.add(
        ContentSnapshot(
          {
            for (final MapEntry(key: col, value: snap) in latest.entries)
              col: {for (final d in snap.docs) d.id: plainData(d.data())},
          },
          fromCache: latest.values.any((s) => s.metadata.isFromCache),
        ),
      );
    }

    controller = StreamController<ContentSnapshot>(
      onListen: () {
        for (final col in ContentCol.all) {
          subs.add(
            _db
                .collection(col)
                .snapshots()
                .listen(
                  (snap) {
                    latest[col] = snap;
                    emit();
                  },
                  onError: controller.addError,
                ),
          );
        }
      },
      onCancel: () async {
        for (final s in subs) {
          await s.cancel();
        }
      },
    );
    return controller.stream;
  }
}
