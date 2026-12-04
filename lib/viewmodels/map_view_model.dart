import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../data/models/app_content.dart';
import '../data/models/place.dart';
import '../data/services/location_service.dart';
import 'content_view_model.dart';

export '../data/services/location_service.dart'
    show LocationException, LocationFailure;

final locationServiceProvider = Provider<LocationService>(
  (ref) => const GeolocatorLocationService(),
);

/// Estado del "Mapa de aventura": filtros, sector elegido, vista de ruta,
/// semáforo y ubicación del explorador.
@immutable
class MapState {
  const MapState({
    this.river,
    this.zone,
    this.selectedId,
    this.routeView = false,
    this.semaforoOpen = false,
    this.me,
    this.locating = false,
  });

  final River? river;
  final Zone? zone;
  final String? selectedId;
  final bool routeView;
  final bool semaforoOpen;
  final LatLng? me;
  final bool locating;

  MapState copyWith({
    Object? river = _keep,
    Object? zone = _keep,
    Object? selectedId = _keep,
    bool? routeView,
    bool? semaforoOpen,
    LatLng? me,
    bool? locating,
  }) => MapState(
    river: identical(river, _keep) ? this.river : river as River?,
    zone: identical(zone, _keep) ? this.zone : zone as Zone?,
    selectedId: identical(selectedId, _keep)
        ? this.selectedId
        : selectedId as String?,
    routeView: routeView ?? this.routeView,
    semaforoOpen: semaforoOpen ?? this.semaforoOpen,
    me: me ?? this.me,
    locating: locating ?? this.locating,
  );

  static const _keep = Object();
}

class MapViewModel extends Notifier<MapState> {
  StreamSubscription<LatLng>? _positionSub;

  AppContent get _content => ref.read(catalogProvider);

  @override
  MapState build() {
    ref.onDispose(() => _positionSub?.cancel());
    return const MapState();
  }

  /// Sectores que pasan los filtros de río y zona.
  List<Place> get visible => visibleIn(_content, state);

  static List<Place> visibleIn(AppContent content, MapState s) => content.places
      .where(
        (p) =>
            (s.river == null || p.river == s.river) &&
            (s.zone == null || p.zone == s.zone),
      )
      .toList();

  void select(String? placeId) => state = state.copyWith(selectedId: placeId);

  void setZone(Zone? z) {
    final selected = state.selectedId == null
        ? null
        : _content.placeById(state.selectedId!);
    state = state.copyWith(
      zone: z,
      selectedId: selected != null && z != null && selected.zone != z
          ? null
          : state.selectedId,
    );
  }

  void setRiver(River? r) {
    final selected = state.selectedId == null
        ? null
        : _content.placeById(state.selectedId!);
    state = state.copyWith(
      river: r,
      selectedId: selected != null && r != null && selected.river != r
          ? null
          : state.selectedId,
    );
  }

  void setRouteView(bool value) => state = state.copyWith(routeView: value);

  void setSemaforoOpen(bool value) =>
      state = state.copyWith(semaforoOpen: value);

  /// Busca la ubicación del explorador y la sigue en vivo. Lanza
  /// [LocationException] si no se pudo (la vista explica por qué).
  Future<LatLng?> locate() async {
    if (state.locating) return null;
    state = state.copyWith(locating: true);
    try {
      final service = ref.read(locationServiceProvider);
      final me = await service.current();
      if (!ref.mounted) return null;
      state = state.copyWith(me: me);
      _positionSub ??= service.watch().listen(
        (p) => state = state.copyWith(me: p),
        onError: (_) {},
      );
      return me;
    } finally {
      if (ref.mounted) state = state.copyWith(locating: false);
    }
  }
}

final mapViewModelProvider =
    NotifierProvider.autoDispose<MapViewModel, MapState>(MapViewModel.new);
