import '../models/river_reading.dart';
import '../remote/sensor_remote.dart';

/// Documentos de la red de sensores (`sensors/{id}`).
abstract interface class SensorRepository {
  Stream<Map<String, SensorDoc>> watch();
}

class FirestoreSensorRepository implements SensorRepository {
  FirestoreSensorRepository(this._remote);

  final SensorRemote _remote;

  @override
  Stream<Map<String, SensorDoc>> watch() => _remote.watch();
}

/// Sin sensores reales (tests): la red usa solo la simulación.
class NoSensorRepository implements SensorRepository {
  const NoSensorRepository();

  @override
  Stream<Map<String, SensorDoc>> watch() => const Stream.empty();
}
