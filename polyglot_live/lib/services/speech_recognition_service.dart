import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import '../models/language_model.dart';

/// Servicio para reconocimiento de voz
class SpeechRecognitionService {
  final SpeechToText _speechToText = SpeechToText();
  bool _isInitialized = false;
  String _lastDeliveredText = '';
  bool _hasDeliveredFinal = false;
  
  bool get isInitialized => _isInitialized;
  bool get isListening => _speechToText.isListening;
  bool get isAvailable => _speechToText.isAvailable;

  /// Inicializa el servicio de reconocimiento de voz
  Future<bool> initialize() async {
    if (_isInitialized) return true;
    
    try {
      _isInitialized = await _speechToText.initialize(
        onError: (error) {
          print('Speech recognition error: ${error.errorMsg}');
        },
        onStatus: (status) {
          print('Speech recognition status: $status');
        },
        debugLogging: false,
      );
      return _isInitialized;
    } catch (e) {
      print('Failed to initialize speech recognition: $e');
      return false;
    }
  }

  /// Obtiene los idiomas disponibles para reconocimiento
  Future<List<String>> getAvailableLocales() async {
    if (!_isInitialized) await initialize();
    final locales = await _speechToText.locales();
    return locales.map((locale) => locale.localeId).toList();
  }

  /// Limpieza agresiva de palabras repetidas para Android
  /// Maneja casos como "puedes puedes puedes traducir traducir"
  String _aggressiveClean(String text) {
    if (text.isEmpty) return text;
    
    final words = text.split(RegExp(r'\s+'));
    if (words.length <= 1) return text;
    
    // Primera pasada: eliminar repeticiones usando una ventana deslizante
    final seen = <String, int>{};
    final result = <String>[];
    
    for (int i = 0; i < words.length; i++) {
      final word = words[i];
      if (word.isEmpty) continue;
      
      final wordLower = word.toLowerCase();
      final lastSeenIndex = seen[wordLower];
      
      // Agregar solo si:
      // 1. Nunca se vio antes, o
      // 2. Se vio hace más de 3 palabras (podría ser uso legítimo)
      if (lastSeenIndex == null || (result.length - lastSeenIndex) > 3) {
        result.add(word);
        seen[wordLower] = result.length - 1;
      }
    }
    
    // Segunda pasada: eliminar consecutivos restantes
    if (result.length <= 1) return result.join(' ');
    
    final finalResult = <String>[result.first];
    for (int i = 1; i < result.length; i++) {
      if (result[i].toLowerCase() != result[i - 1].toLowerCase()) {
        finalResult.add(result[i]);
      }
    }
    
    return finalResult.join(' ');
  }

  /// Inicia la escucha de voz
  Future<void> startListening({
    required Language language,
    required Function(String text, bool isFinal) onResult,
    required Function() onListeningComplete,
  }) async {
    if (!_isInitialized) {
      final initialized = await initialize();
      if (!initialized) {
        throw Exception('Speech recognition not available');
      }
    }

    _lastDeliveredText = '';
    _hasDeliveredFinal = false;
    
    await _speechToText.listen(
      onResult: (SpeechRecognitionResult result) {
        String text = result.recognizedWords.trim();
        
        if (text.isEmpty) return;
        
        if (kIsWeb) {
          // Web: funciona bien, enviar directamente
          if (text != _lastDeliveredText) {
            _lastDeliveredText = text;
            onResult(text, result.finalResult);
            if (result.finalResult) {
              onListeningComplete();
            }
          }
        } else {
          // Android: aplicar limpieza agresiva y solo enviar resultado final
          text = _aggressiveClean(text);
          
          if (result.finalResult && !_hasDeliveredFinal && text.isNotEmpty) {
            _hasDeliveredFinal = true;
            _lastDeliveredText = text;
            onResult(text, true);
            onListeningComplete();
          }
        }
      },
      localeId: language.speechCode,
      listenMode: kIsWeb ? ListenMode.dictation : ListenMode.search,
      cancelOnError: false,
      partialResults: kIsWeb, // Solo en web
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
    );
  }

  /// Detiene la escucha de voz
  Future<void> stopListening() async {
    await _speechToText.stop();
    _lastDeliveredText = '';
    _hasDeliveredFinal = false;
  }

  /// Cancela la escucha de voz
  Future<void> cancelListening() async {
    await _speechToText.cancel();
    _lastDeliveredText = '';
    _hasDeliveredFinal = false;
  }

  /// Libera los recursos
  void dispose() {
    _speechToText.cancel();
  }
}
