import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/explorer.dart';
import 'explorer_repository.dart';

/// Avance que guardaban en el teléfono las versiones anteriores de RÍOVA.
/// Solo se usa una vez, para subirlo a Firestore; después se borra.
class LegacyProgressStore {
  LegacyProgressStore(this._prefs);

  final SharedPreferencesAsync _prefs;

  static const profileKey = 'riova.profile.v1';
  static const progressKey = 'riova.progress.v1';

  /// `null` si no hay nada que migrar.
  Future<ExplorerSnapshot?> read() async {
    final rawProfile = await _prefs.getString(profileKey);
    if (rawProfile == null) return null;
    try {
      final profile = ExplorerProfile.fromJson(
        jsonDecode(rawProfile) as Map<String, Object?>,
      );
      final rawProgress = await _prefs.getString(progressKey);
      final progress = rawProgress == null
          ? const ExplorerProgress()
          : ExplorerProgress.fromJson(
              jsonDecode(rawProgress) as Map<String, Object?>,
            );
      return ExplorerSnapshot(
        profile: profile,
        progress: progress,
        fromLegacy: true,
      );
    } on FormatException {
      return null;
    }
  }

  Future<void> clear() async {
    await _prefs.remove(profileKey);
    await _prefs.remove(progressKey);
  }
}
