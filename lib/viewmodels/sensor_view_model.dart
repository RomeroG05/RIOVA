import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/river_reading.dart';
import 'providers.dart';

/// Red de sensores de los ríos de Loja (semáforo fluvial).
///
/// Cada [interval] pide las lecturas al [SensorRepository] (API de sensores:
/// hoy el simulador de Docker, mañana la de la universidad). Si una petición
/// falla, se conservan las últimas lecturas y se reintenta en el siguiente
/// ciclo.
class SensorViewModel extends Notifier<Map<String, RiverReading>> {
  static const interval = Duration(seconds: 4);

  bool _busy = false;

  @override
  Map<String, RiverReading> build() {
    final timer = Timer.periodic(interval, (_) => refresh());
    ref.onDispose(timer.cancel);
    Future.microtask(refresh);
    return const {};
  }

  /// Pide las lecturas actuales (no encadena peticiones si una sigue en
  /// curso).
  Future<void> refresh() async {
    if (_busy) return;
    _busy = true;
    try {
      final readings = await ref.read(sensorRepositoryProvider).fetchReadings();
      if (ref.mounted) state = Map.unmodifiable(readings);
    } on Exception catch (e) {
      debugPrint('[RÍOVA] Sensores: $e');
    } finally {
      _busy = false;
    }
  }
}

/// `autoDispose`: la consulta periódica solo corre mientras alguna pantalla
/// visible (mapa o ficha de un lugar) muestra las lecturas. Antes seguía
/// cada 4 s durante toda la sesión, gastando datos y batería.
final sensorNetworkProvider =
    NotifierProvider.autoDispose<SensorViewModel, Map<String, RiverReading>>(
      SensorViewModel.new,
    );

/// Lectura actual de un sector.
final placeReadingProvider = Provider.autoDispose.family<RiverReading?, String>(
  (ref, placeId) => ref.watch(sensorNetworkProvider.select((m) => m[placeId])),
);

/// Resumen de toda la red para el semáforo.
@immutable
class NetworkSummary {
  const NetworkSummary(this.averageQuality, this.alerts);
  final double averageQuality;
  final int alerts;

  String get label => averageQuality >= 85
      ? 'Excelente'
      : averageQuality >= 75
      ? 'Bueno'
      : 'Regular';
}

final networkSummaryProvider = Provider.autoDispose<NetworkSummary>((ref) {
  final readings = ref.watch(sensorNetworkProvider).values;
  if (readings.isEmpty) return const NetworkSummary(0, 0);
  final avg =
      readings.fold<double>(0, (s, r) => s + r.quality) / readings.length;
  final alerts = readings.where((r) => r.status == RiverStatus.alert).length;
  return NetworkSummary(avg, alerts);
});
