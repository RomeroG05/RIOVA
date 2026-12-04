import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';
import 'settings_view_model.dart';

/// Lectura en voz alta del "¿Sabías que…?", el relato histórico y la
/// biblioteca. El estado es el identificador del texto que se está leyendo
/// (o `null` si no se lee nada).
class TtsViewModel extends Notifier<String?> {
  @override
  String? build() {
    final tts = ref.watch(ttsServiceProvider);
    tts.onDone = () => state = null;
    ref.listen(
      settingsProvider.select((s) => s.voiceSpeed),
      (_, speed) => tts.setRate(speed.rate),
      fireImmediately: true,
    );
    ref.onDispose(() => tts.onDone = null);
    return null;
  }

  /// Lee [text]; si ya se estaba leyendo ese mismo [id], lo detiene.
  Future<void> toggle(String id, String text) async {
    final tts = ref.read(ttsServiceProvider);
    if (state == id) {
      await stop();
      return;
    }
    await tts.stop();
    state = id;
    final started = await tts.speak(text);
    if (!started && state == id) state = null;
  }

  Future<void> stop() async {
    await ref.read(ttsServiceProvider).stop();
    state = null;
  }
}

final ttsProvider = NotifierProvider<TtsViewModel, String?>(TtsViewModel.new);
