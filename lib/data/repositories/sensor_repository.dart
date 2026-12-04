import '../models/river_reading.dart';
import '../remote/sensor_api.dart';

/// Lecturas actuales de la red de sensores, por id de sector.
abstract interface class SensorRepository {
  Future<Map<String, RiverReading>> fetchReadings();
}

/// Lee de la API de sensores (hoy el simulador de Docker; mañana la API de
/// la universidad). El único punto a cambiar es [SensorApi.fetchReadings].
class ApiSensorRepository implements SensorRepository {
  ApiSensorRepository(this._api);

  final SensorApi _api;

  @override
  Future<Map<String, RiverReading>> fetchReadings() => _api.fetchReadings();
}

/// Lecturas fijas en memoria (tests).
class InMemorySensorRepository implements SensorRepository {
  InMemorySensorRepository([this.readings = const {}]);

  Map<String, RiverReading> readings;

  @override
  Future<Map<String, RiverReading>> fetchReadings() async => readings;
}
