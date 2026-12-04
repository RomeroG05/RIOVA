import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Por qué no se pudo obtener la ubicación.
enum LocationFailure { serviceOff, denied, timeout, failed }

class LocationException implements Exception {
  const LocationException(this.reason);
  final LocationFailure reason;
}

/// GPS del teléfono (fuente de datos de plataforma).
abstract interface class LocationService {
  /// Pide permiso si hace falta y devuelve la posición actual. Lanza
  /// [LocationException] si no se puede.
  Future<LatLng> current();

  /// Posición en vivo (cada ~8 m).
  Stream<LatLng> watch();
}

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<LatLng> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const LocationException(LocationFailure.serviceOff);
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        throw const LocationException(LocationFailure.denied);
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LatLng(pos.latitude, pos.longitude);
    } on LocationException {
      rethrow;
    } on TimeoutException {
      throw const LocationException(LocationFailure.timeout);
    } catch (_) {
      throw const LocationException(LocationFailure.failed);
    }
  }

  @override
  Stream<LatLng> watch() => Geolocator.getPositionStream(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 8,
    ),
  ).map((p) => LatLng(p.latitude, p.longitude));
}
