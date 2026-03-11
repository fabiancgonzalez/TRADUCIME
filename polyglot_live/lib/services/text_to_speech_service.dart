import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_tts/flutter_tts.dart';
import '../models/language_model.dart';

/// Servicio para síntesis de voz (Text-to-Speech)
class TextToSpeechService {
  FlutterTts? _flutterTts;
  bool _isInitialized = false;
  bool _isSpeaking = false;

  bool get isSpeaking => _isSpeaking;

  /// Inicializa el servicio TTS
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _flutterTts = FlutterTts();
      
      if (kIsWeb) {
        // Configuración específica para web
        await _flutterTts!.setVolume(1.0);
        await _flutterTts!.setSpeechRate(0.9); // Web necesita velocidad más alta
        await _flutterTts!.setPitch(1.0);
      } else {
        await _flutterTts!.setSharedInstance(true);
        await _flutterTts!.setSpeechRate(0.5);
        await _flutterTts!.setVolume(1.0);
        await _flutterTts!.setPitch(1.0);
      }

      _flutterTts!.setStartHandler(() {
        _isSpeaking = true;
      });

      _flutterTts!.setCompletionHandler(() {
        _isSpeaking = false;
      });

      _flutterTts!.setCancelHandler(() {
        _isSpeaking = false;
      });

      _flutterTts!.setErrorHandler((message) {
        _isSpeaking = false;
        print('TTS Error: $message');
      });

      _isInitialized = true;
    } catch (e) {
      print('TTS initialization error: $e');
      _isInitialized = true; // Marcar como inicializado para evitar reintentos
    }
  }

  /// Obtiene los idiomas disponibles para TTS
  Future<List<String>> getAvailableLanguages() async {
    if (_flutterTts == null) return [];
    try {
      final languages = await _flutterTts!.getLanguages;
      return List<String>.from(languages ?? []);
    } catch (e) {
      return [];
    }
  }

  /// Reproduce el texto en el idioma especificado
  Future<void> speak(String text, Language language) async {
    if (!_isInitialized) await initialize();
    if (text.isEmpty || _flutterTts == null) return;

    try {
      await stop();
      
      // Configurar el idioma - en web usar código simplificado
      final langCode = kIsWeb ? language.code : language.ttsCode;
      await _flutterTts!.setLanguage(langCode);
      
      _isSpeaking = true;
      
      // Reproducir el texto
      await _flutterTts!.speak(text);
    } catch (e) {
      print('TTS speak error: $e');
      _isSpeaking = false;
    }
  }

  /// Detiene la reproducción actual
  Future<void> stop() async {
    try {
      await _flutterTts?.stop();
    } catch (e) {
      print('TTS stop error: $e');
    }
    _isSpeaking = false;
  }

  /// Pausa la reproducción actual
  Future<void> pause() async {
    try {
      await _flutterTts?.pause();
    } catch (e) {
      print('TTS pause error: $e');
    }
  }

  /// Configura la velocidad de habla (0.0 - 1.0)
  Future<void> setSpeechRate(double rate) async {
    try {
      await _flutterTts?.setSpeechRate(rate.clamp(0.0, 1.0));
    } catch (e) {
      print('TTS setSpeechRate error: $e');
    }
  }

  /// Configura el volumen (0.0 - 1.0)
  Future<void> setVolume(double volume) async {
    try {
      await _flutterTts?.setVolume(volume.clamp(0.0, 1.0));
    } catch (e) {
      print('TTS setVolume error: $e');
    }
  }

  /// Configura el tono de voz (0.5 - 2.0)
  Future<void> setPitch(double pitch) async {
    try {
      await _flutterTts?.setPitch(pitch.clamp(0.5, 2.0));
    } catch (e) {
      print('TTS setPitch error: $e');
    }
  }

  /// Libera los recursos
  void dispose() {
    try {
      _flutterTts?.stop();
    } catch (e) {
      print('TTS dispose error: $e');
    }
  }
}
