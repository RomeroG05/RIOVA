import 'dart:math' as math;

import 'package:riova/data/models/place.dart';
import 'package:riova/data/models/river_reading.dart';

// Los dos tramos que el periódico describe como más contaminados
// (escombrera de El Capulí y vertidos sin tratar en Sauces Norte II).
const _dirty = {'capuli1', 'sauces2'};

/// Línea base de fábrica de un sector (`sensors/{id}.baseline`).
SensorBaseline defaultBaseline(Place p) {
  final seeded = math.Random(p.totem * 7919);
  double round(double v) => double.parse(v.toStringAsFixed(2));
  return SensorBaseline(
    quality: round(
      _dirty.contains(p.id)
          ? 68 + seeded.nextDouble() * 4
          : 84 + seeded.nextDouble() * 10,
    ),
    level: round(0.6 + seeded.nextDouble() * 0.35),
    temperature: round(14.5 + seeded.nextDouble() * 3),
    ph: round(7.0 + seeded.nextDouble() * 0.6),
  );
}
