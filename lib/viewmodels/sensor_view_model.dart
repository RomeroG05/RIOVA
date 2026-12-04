import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/river_reading.dart';
import 'content_view_model.dart';
import 'providers.dart';

/// Red de sensores de los ríos de Loja (semáforo fluvial).
///
/// Cada sector tiene una línea base (`sensors/{id}.baseline` en Firestore) y
/// cada 4 s sus valores dan un paseo aleatorio acotado alrededor de ella
/// (simulación). Si un sensor IoT real escribe `live: {...}` + `liveAt` (de
/// hace menos de 15 min), esa lectura reemplaza a la simulación.
class SensorViewModel extends Notifier<Map<String, RiverReading>> {
  static const interval = Duration(seconds: 4);
  static const _liveMaxAge = Duration(minutes: 15);

  final _rand = math.Random();
  final _baselines = <String, SensorBaseline>{};
  final _live = <String, RiverReading>{};

  @override
  Map<String, RiverReading> build() {
    final timer = Timer.periodic(interval, (_) => _tick());
    ref.onDispose(timer.cancel);
    _setBaselines(ref.read(catalogProvider).sensors);
    ref.listen(
      contentProvider,
      (_, next) => next.whenData((c) => _setBaselines(c.sensors)),
    );
    final sub = ref
        .watch(sensorRepositoryProvider)
        .watch()
        .listen(
          _applyRemote,
          onError: (Object e) => debugPrint('[RÍOVA] Sensores remotos: $e'),
        );
    ref.onDispose(sub.cancel);
    final now = DateTime.now();
    return {
      for (final MapEntry(key: id, value: b) in _baselines.entries)
        id: RiverReading(
          quality: b.quality,
          level: b.level,
          temperature: b.temperature,
          ph: b.ph,
          at: now,
        ),
    };
  }

  void _setBaselines(Map<String, SensorBaseline> baselines) {
    _baselines
      ..clear()
      ..addAll(baselines);
  }

  double _walk(double value, double base, double step, double spread) {
    final next = value + (_rand.nextDouble() * 2 - 1) * step;
    // Tirón suave hacia la línea base para que no se desvíe.
    final pulled = next + (base - next) * 0.15;
    return pulled.clamp(base - spread, base + spread);
  }

  void _applyRemote(Map<String, SensorDoc> docs) {
    for (final MapEntry(key: id, value: d) in docs.entries) {
      if (!_baselines.containsKey(id)) continue;
      if (d.baseline case final b?) _baselines[id] = b;
      final live = d.live;
      if (live != null && DateTime.now().difference(live.at) < _liveMaxAge) {
        _live[id] = live;
      } else {
        _live.remove(id);
      }
    }
    _tick();
  }

  void _tick() {
    final now = DateTime.now();
    state = {
      for (final MapEntry(key: id, value: b) in _baselines.entries)
        id: () {
          final real = _live[id];
          if (real != null && now.difference(real.at) < _liveMaxAge) {
            return real;
          }
          final r = state[id];
          if (r == null) {
            return RiverReading(
              quality: b.quality,
              level: b.level,
              temperature: b.temperature,
              ph: b.ph,
              at: now,
            );
          }
          return RiverReading(
            quality: _walk(r.quality, b.quality, 1.6, 5).clamp(0, 100),
            level: _walk(r.level, b.level, 0.03, 0.12),
            temperature: _walk(r.temperature, b.temperature, 0.15, 0.8),
            ph: _walk(r.ph, b.ph, 0.04, 0.2),
            at: now,
          );
        }(),
    };
  }
}

final sensorNetworkProvider =
    NotifierProvider<SensorViewModel, Map<String, RiverReading>>(
      SensorViewModel.new,
    );

/// Lectura actual de un sector.
final placeReadingProvider = Provider.family<RiverReading?, String>(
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

final networkSummaryProvider = Provider<NetworkSummary>((ref) {
  final readings = ref.watch(sensorNetworkProvider).values;
  if (readings.isEmpty) return const NetworkSummary(0, 0);
  final avg =
      readings.fold<double>(0, (s, r) => s + r.quality) / readings.length;
  final alerts = readings.where((r) => r.status == RiverStatus.alert).length;
  return NetworkSummary(avg, alerts);
});
