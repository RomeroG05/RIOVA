import 'package:meta/meta.dart';

enum RiverStatus { clean, alert }

/// Lectura de un sensor IoT de calidad del agua.
@immutable
class RiverReading {
  const RiverReading({
    required this.quality,
    required this.level,
    required this.temperature,
    required this.ph,
    required this.at,
    this.live = false,
  });

  /// `true` si viene de un sensor real; `false` si es del simulador.
  final bool live;

  /// 0–100 %
  final double quality;

  /// Nivel del agua en metros.
  final double level;
  final double temperature;
  final double ph;
  final DateTime at;

  RiverStatus get status =>
      quality >= 75 ? RiverStatus.clean : RiverStatus.alert;

  String get qualityLabel => quality >= 85
      ? 'Limpia'
      : quality >= 75
      ? 'Buena'
      : 'Con residuos';

  String get levelLabel => level < 1.1
      ? 'Normal'
      : level < 1.5
      ? 'Alto'
      : 'Crecida';

  String get temperatureLabel => temperature < 17 ? 'Fresca' : 'Tibia';

  String get phLabel => (ph >= 6.8 && ph <= 7.8) ? 'Óptimo' : 'Vigilar';

  String get flowLabel => level < 1.1 ? 'Flujo Estable' : 'Caudal en aumento';
}
