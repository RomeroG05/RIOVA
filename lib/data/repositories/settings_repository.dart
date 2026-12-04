import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

/// Dónde se guardan los ajustes del dispositivo. Es lo único que queda en
/// almacenamiento local: se necesita antes del primer cuadro (tema, tamaño de
/// letra), sin esperar a la red ni a la sesión.
abstract interface class SettingsRepository {
  AppSettings load();
  Future<void> save(AppSettings settings);
}

class InMemorySettingsRepository implements SettingsRepository {
  InMemorySettingsRepository([this._value = const AppSettings()]);

  AppSettings _value;

  @override
  AppSettings load() => _value;

  @override
  Future<void> save(AppSettings settings) async => _value = settings;
}

class PrefsSettingsRepository implements SettingsRepository {
  PrefsSettingsRepository(this._prefs);

  final SharedPreferencesWithCache _prefs;
  static const key = 'riova.settings.v1';

  static Future<PrefsSettingsRepository> open() async =>
      PrefsSettingsRepository(
        await SharedPreferencesWithCache.create(
          cacheOptions: const SharedPreferencesWithCacheOptions(
            allowList: {key},
          ),
        ),
      );

  @override
  AppSettings load() {
    final raw = _prefs.getString(key);
    if (raw == null) return const AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } on FormatException {
      return const AppSettings();
    }
  }

  @override
  Future<void> save(AppSettings settings) =>
      _prefs.setString(key, jsonEncode(settings.toJson()));
}
