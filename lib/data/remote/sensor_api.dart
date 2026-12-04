import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/river_reading.dart';

/// URL base de la API de sensores.
///
/// Por defecto, el simulador (sensor-sim/) desplegado en Cloud Run: funciona
/// en cualquier teléfono y red, sin la PC. Para usar otro destino:
///
///   flutter run --dart-define=SENSOR_API_URL=http://10.0.2.2:8080
///   (simulador en Docker de la PC, visto desde el emulador)
///
///   flutter run --dart-define=SENSOR_API_URL=http://192.168.1.50:8080
///   (simulador en Docker, teléfono físico en la misma Wi-Fi: IP LAN de la PC)
///
///   flutter run --dart-define=SENSOR_API_URL=https://api.universidad...
///   (API de la universidad)
const sensorApiBaseUrl = String.fromEnvironment(
  'SENSOR_API_URL',
  defaultValue: 'https://riova-sensor-sim-325607436898.us-east1.run.app',
);

/// La API de sensores no respondió o respondió algo que no se entiende.
class SensorApiException implements Exception {
  const SensorApiException(this.message);
  final String message;

  @override
  String toString() => 'SensorApiException: $message';
}

/// Cliente HTTP de la red de sensores. Es la ÚNICA fuente de lecturas de la
/// app: repositorio, ViewModel y pantallas no saben de dónde salen.
class SensorApi {
  SensorApi({http.Client? client, String baseUrl = sensorApiBaseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl.endsWith('/')
          ? baseUrl.substring(0, baseUrl.length - 1)
          : baseUrl;

  final http.Client _client;
  final String _baseUrl;

  static const timeout = Duration(seconds: 5);

  // ╔════════════════════════════════════════════════════════════════════╗
  // ║  REEMPLAZAR AQUÍ CUANDO LLEGUE LA API DE LA UNIVERSIDAD           ║
  // ║                                                                    ║
  // ║  Solo cambia el endpoint, los headers (p. ej. token) y la lectura  ║
  // ║  del JSON. Debe seguir devolviendo:                                ║
  // ║    { idDelSector: RiverReading(quality 0-100 %, level m,          ║
  // ║      temperature °C, ph, at, live: true) }                         ║
  // ║  Los ids de sector son los de Firestore (`sectors/{id}`: tebaida,  ║
  // ║  jipiro, …). Nada más en la app necesita cambiar.                  ║
  // ╚════════════════════════════════════════════════════════════════════╝
  Future<Map<String, RiverReading>> fetchReadings() async {
    final http.Response res;
    try {
      res = await _client
          .get(Uri.parse('$_baseUrl/readings'))
          .timeout(timeout);
    } on Exception catch (e) {
      throw SensorApiException('Sin respuesta de $_baseUrl: $e');
    }
    if (res.statusCode != 200) {
      throw SensorApiException('HTTP ${res.statusCode} en $_baseUrl/readings');
    }

    // Formato del simulador (sensor-sim/server.mjs):
    // { "simulated": true,
    //   "readings": { "<id>": { "quality", "level", "temperature", "ph",
    //                           "at": ISO-8601 } } }
    final Object? body;
    try {
      body = jsonDecode(utf8.decode(res.bodyBytes));
    } on FormatException catch (e) {
      throw SensorApiException('JSON inválido: ${e.message}');
    }
    if (body is! Map || body['readings'] is! Map) {
      throw const SensorApiException('Falta "readings" en la respuesta');
    }
    final live = body['simulated'] != true;
    final now = DateTime.now();
    return {
      for (final MapEntry(:key, :value) in (body['readings'] as Map).entries)
        if (key is String && value is Map)
          key: ?_reading(value, live: live, fallbackAt: now),
    };
  }

  static RiverReading? _reading(
    Map<Object?, Object?> m, {
    required bool live,
    required DateTime fallbackAt,
  }) {
    double? n(String k) => switch (m[k]) {
      final num v => v.toDouble(),
      _ => null,
    };
    final q = n('quality'), l = n('level'), t = n('temperature'), ph = n('ph');
    if (q == null || l == null || t == null || ph == null) return null;
    final at = m['at'] is String ? DateTime.tryParse(m['at']! as String) : null;
    return RiverReading(
      quality: q.clamp(0, 100),
      level: l,
      temperature: t,
      ph: ph,
      at: at?.toLocal() ?? fallbackAt,
      live: live,
    );
  }
}
