import 'package:meta/meta.dart';

/// Tema elegido en Ajustes. La vista lo traduce a `ThemeMode`.
enum AppThemeMode { system, light, dark }

/// Tamaños de letra que se ofrecen en Ajustes (multiplican la escala del
/// sistema).
enum TextSize {
  small('Pequeña', 0.9),
  normal('Normal', 1.0),
  large('Grande', 1.15),
  huge('Muy grande', 1.3);

  const TextSize(this.label, this.scale);
  final String label;
  final double scale;
}

/// Velocidad de la voz de Río al leer en voz alta.
enum VoiceSpeed {
  slow('Lenta', 0.35),
  normal('Normal', 0.45),
  fast('Rápida', 0.55);

  const VoiceSpeed(this.label, this.rate);
  final String label;
  final double rate;
}

/// Preferencias del DISPOSITIVO. Es lo único que se guarda solo en el
/// teléfono (SharedPreferences): hace falta antes del primer cuadro, sin
/// esperar a la red ni a la sesión.
@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = AppThemeMode.system,
    this.textSize = TextSize.normal,
    this.reduceMotion = false,
    this.voiceSpeed = VoiceSpeed.normal,
  });

  final AppThemeMode themeMode;
  final TextSize textSize;

  /// Quita las animaciones aunque el sistema no lo pida.
  final bool reduceMotion;
  final VoiceSpeed voiceSpeed;

  AppSettings copyWith({
    AppThemeMode? themeMode,
    TextSize? textSize,
    bool? reduceMotion,
    VoiceSpeed? voiceSpeed,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    textSize: textSize ?? this.textSize,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    voiceSpeed: voiceSpeed ?? this.voiceSpeed,
  );

  Map<String, Object?> toJson() => {
    'themeMode': themeMode.name,
    'textSize': textSize.name,
    'reduceMotion': reduceMotion,
    'voiceSpeed': voiceSpeed.name,
  };

  factory AppSettings.fromJson(Map<String, Object?> json) {
    T pick<T extends Enum>(List<T> values, Object? name, T fallback) =>
        values.where((v) => v.name == name).firstOrNull ?? fallback;
    return AppSettings(
      themeMode: pick(
        AppThemeMode.values,
        json['themeMode'],
        AppThemeMode.system,
      ),
      textSize: pick(TextSize.values, json['textSize'], TextSize.normal),
      reduceMotion: json['reduceMotion'] == true,
      voiceSpeed: pick(
        VoiceSpeed.values,
        json['voiceSpeed'],
        VoiceSpeed.normal,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.themeMode == themeMode &&
      other.textSize == textSize &&
      other.reduceMotion == reduceMotion &&
      other.voiceSpeed == voiceSpeed;

  @override
  int get hashCode =>
      Object.hash(themeMode, textSize, reduceMotion, voiceSpeed);
}
