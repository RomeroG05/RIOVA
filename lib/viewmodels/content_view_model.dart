import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/app_content.dart';
import 'providers.dart';
export '../data/remote/codecs/content_codec.dart' show ContentException;

/// Contenido de la app desde Firestore, en tiempo real: si el equipo edita un
/// sector en la consola, las pantallas se redibujan con el texto nuevo.
class ContentViewModel extends StreamNotifier<AppContent> {
  @override
  Stream<AppContent> build() => ref.watch(contentRepositoryProvider).watch();

  /// Vuelve a intentar tras un error (por ejemplo, sin conexión).
  void retry() => ref.invalidateSelf();
}

final contentProvider = StreamNotifierProvider<ContentViewModel, AppContent>(
  ContentViewModel.new,
);

/// El contenido ya cargado. Solo para pantallas que están detrás de la
/// puerta de carga de `app.dart` (que espera a que haya datos).
final catalogProvider = Provider<AppContent>(
  (ref) => ref.watch(contentProvider).requireValue,
);
