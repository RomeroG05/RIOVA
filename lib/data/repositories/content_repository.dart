import 'dart:async';

import '../models/app_content.dart';
import '../remote/codecs/content_codec.dart';
import '../remote/content_remote.dart';

/// Fuente del contenido de la app (sectores, juegos, medallas, tienda…).
abstract interface class ContentRepository {
  /// Emite el contenido y vuelve a emitir cuando cambia en el servidor.
  /// Emite un error [ContentException] si el contenido está incompleto.
  Stream<AppContent> watch();
}

/// Contenido en Cloud Firestore (con caché sin conexión).
class FirestoreContentRepository implements ContentRepository {
  FirestoreContentRepository(this._remote);

  final ContentRemote _remote;

  @override
  Stream<AppContent> watch() => _remote.watch().transform(
    StreamTransformer.fromHandlers(
      handleData: (snap, sink) {
        try {
          sink.add(ContentCodec.contentFromDocs(snap.collections));
        } on ContentException catch (e) {
          // Si todo salió de la caché y falta contenido, es el primer
          // arranque sin internet: el servidor lo mandará al conectarse.
          sink.addError(
            snap.fromCache
                ? const ContentException(
                    'Conéctate a internet para descargar la aventura.',
                    offline: true,
                  )
                : e,
          );
        }
      },
    ),
  );
}

/// Contenido fijo en memoria (tests y vistas previas).
class InMemoryContentRepository implements ContentRepository {
  InMemoryContentRepository(this.content);

  final AppContent content;

  @override
  Stream<AppContent> watch() => Stream.value(content);
}
