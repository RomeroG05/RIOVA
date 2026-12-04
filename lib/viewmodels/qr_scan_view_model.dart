import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/place.dart';
import 'content_view_model.dart';
import 'explorer_view_model.dart';
import 'rules/progress_rules.dart';

/// Estado del escáner de tótems QR.
@immutable
class QrScanState {
  const QrScanState({
    this.detected,
    this.invalidScans = 0,
    this.validating = false,
  });

  /// Tótem reconocido (falta confirmarlo).
  final Place? detected;

  /// Códigos que no eran de RÍOVA (para animar el visor).
  final int invalidScans;
  final bool validating;
}

/// Qué pasó al leer un código.
enum ScanResult { newPlace, samePlace, invalid }

class QrScanViewModel extends Notifier<QrScanState> {
  @override
  QrScanState build() => const QrScanState();

  /// Lee un código (de la cámara o escrito). `null` si no es de un tótem.
  Place? decode(String raw) => ref.read(catalogProvider).placeFromCode(raw);

  /// Procesa un código leído por la cámara.
  ScanResult scan(String raw) {
    final place = decode(raw);
    if (place == null) {
      state = QrScanState(
        detected: state.detected,
        invalidScans: state.invalidScans + 1,
        validating: state.validating,
      );
      return ScanResult.invalid;
    }
    if (place.id == state.detected?.id) return ScanResult.samePlace;
    select(place);
    return ScanResult.newPlace;
  }

  /// Marca [place] como detectado (p. ej. con el código escrito a mano).
  void select(Place place) => state = QrScanState(
    detected: place,
    invalidScans: state.invalidScans,
    validating: state.validating,
  );

  /// Registra la visita al tótem detectado y devuelve el premio. `null` si
  /// no hay tótem o ya se está validando.
  (Place, RewardOutcome)? validate() {
    final place = state.detected;
    if (place == null || state.validating) return null;
    state = QrScanState(
      detected: place,
      invalidScans: state.invalidScans,
      validating: true,
    );
    return (place, ref.read(explorerProvider.notifier).registerVisit(place));
  }
}

final qrScanProvider =
    NotifierProvider.autoDispose<QrScanViewModel, QrScanState>(
      QrScanViewModel.new,
    );
