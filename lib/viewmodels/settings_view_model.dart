import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/app_settings.dart';
import 'providers.dart';

/// Ajustes del dispositivo (tema, letra, movimiento, voz).
class SettingsViewModel extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(settingsRepositoryProvider).load();

  void _set(AppSettings next) {
    if (next == state) return;
    state = next;
    ref.read(settingsRepositoryProvider).save(next);
  }

  void setThemeMode(AppThemeMode mode) => _set(state.copyWith(themeMode: mode));
  void setTextSize(TextSize size) => _set(state.copyWith(textSize: size));
  void setReduceMotion(bool value) => _set(state.copyWith(reduceMotion: value));
  void setVoiceSpeed(VoiceSpeed speed) =>
      _set(state.copyWith(voiceSpeed: speed));
}

final settingsProvider = NotifierProvider<SettingsViewModel, AppSettings>(
  SettingsViewModel.new,
);
