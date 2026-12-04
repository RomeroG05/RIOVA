import 'package:flutter_tts/flutter_tts.dart';

/// Texto a voz del sistema Android (fuente de datos de plataforma). El
/// estado "qué se está leyendo" lo lleva `TtsViewModel`.
abstract interface class TtsService {
  /// Se llama cuando termina, se cancela o falla una lectura.
  set onDone(void Function()? callback);

  void setRate(double rate);

  /// `true` si la lectura empezó.
  Future<bool> speak(String text);
  Future<void> stop();
  void dispose();
}

class FlutterTtsService implements TtsService {
  FlutterTtsService(double rate) : _rate = rate {
    _tts.setCompletionHandler(_done);
    _tts.setCancelHandler(_done);
    _tts.setErrorHandler((_) => _done());
  }

  final FlutterTts _tts = FlutterTts();
  bool _configured = false;
  double _rate;
  void Function()? _onDone;

  @override
  set onDone(void Function()? callback) => _onDone = callback;

  void _done() => _onDone?.call();

  @override
  void setRate(double rate) {
    _rate = rate;
    if (_configured) _tts.setSpeechRate(rate);
  }

  Future<void> _configure() async {
    if (_configured) return;
    _configured = true;
    for (final lang in const ['es-EC', 'es-US', 'es-419', 'es-ES']) {
      final ok = await _tts.isLanguageAvailable(lang);
      if (ok == true) {
        await _tts.setLanguage(lang);
        break;
      }
    }
    await _tts.setSpeechRate(_rate);
    await _tts.setPitch(1.08);
  }

  @override
  Future<bool> speak(String text) async {
    await _configure();
    final result = await _tts.speak(text);
    return result == 1;
  }

  @override
  Future<void> stop() => _tts.stop();

  @override
  void dispose() => _tts.stop();
}

/// Sin voz (tests).
class SilentTtsService implements TtsService {
  @override
  set onDone(void Function()? callback) {}
  @override
  void setRate(double rate) {}
  @override
  Future<bool> speak(String text) async => true;
  @override
  Future<void> stop() async {}
  @override
  void dispose() {}
}
