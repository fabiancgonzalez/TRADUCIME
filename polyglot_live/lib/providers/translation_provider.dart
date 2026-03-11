import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/services.dart';

/// Limpia palabras repetidas - algoritmo agresivo para Android Speech
/// Detecta patrones como "puedes puedes puedes" o "hola hola mundo mundo"
String _cleanDuplicateWords(String text) {
  if (text.isEmpty) return text;
  
  final words = text.split(RegExp(r'\s+'));
  if (words.length <= 1) return text;
  
  final cleaned = <String>[];
  final recentWords = <String>[]; // Últimas 5 palabras para detectar repeticiones
  
  for (final word in words) {
    if (word.isEmpty) continue;
    
    final wordLower = word.toLowerCase();
    
    // Contar cuántas veces aparece esta palabra en las últimas 5
    final recentCount = recentWords.where((w) => w == wordLower).length;
    
    // Solo agregar si no aparece más de 1 vez en las últimas 5 palabras
    if (recentCount < 1) {
      cleaned.add(word);
    }
    
    // Mantener historial de últimas 5 palabras
    recentWords.add(wordLower);
    if (recentWords.length > 5) {
      recentWords.removeAt(0);
    }
  }
  
  // Segunda pasada: eliminar consecutivos que pudieron quedar
  if (cleaned.length <= 1) return cleaned.join(' ');
  
  final finalCleaned = <String>[cleaned.first];
  for (int i = 1; i < cleaned.length; i++) {
    if (cleaned[i].toLowerCase() != cleaned[i - 1].toLowerCase()) {
      finalCleaned.add(cleaned[i]);
    }
  }
  
  return finalCleaned.join(' ');
}

/// Provider principal para manejar el estado de la traducción
class TranslationProvider extends ChangeNotifier {
  // Servicios - Usar servicio híbrido para Android
  final HybridSpeechService _speechService = HybridSpeechService();
  final TextToSpeechService _ttsService = TextToSpeechService();
  final TranslationService _translationService = TranslationService();
  final PermissionService _permissionService = PermissionService();

  // Estado
  TranslationStatus _status = TranslationStatus.idle;
  Language _sourceLanguage = SupportedLanguages.spanish;
  Language _targetLanguage = SupportedLanguages.english;
  String _recognizedText = '';
  String _translatedText = '';
  String _errorMessage = '';
  bool _isInitialized = false;
  bool _autoSpeak = true;
  List<TranslationResult> _history = [];
  String _lastFinalText = ''; // Para evitar traducciones duplicadas
  bool _isTranslating = false; // Para evitar interrupciones de TTS

  // Getters
  TranslationStatus get status => _status;
  Language get sourceLanguage => _sourceLanguage;
  Language get targetLanguage => _targetLanguage;
  String get recognizedText => _recognizedText;
  String get translatedText => _translatedText;
  String get errorMessage => _errorMessage;
  bool get isInitialized => _isInitialized;
  bool get autoSpeak => _autoSpeak;
  List<TranslationResult> get history => List.unmodifiable(_history);
  
  bool get isListening => _status == TranslationStatus.listening;
  bool get isProcessing => _status == TranslationStatus.processing || 
                           _status == TranslationStatus.translating;
  bool get isSpeaking => _status == TranslationStatus.speaking;
  bool get hasError => _status == TranslationStatus.error;

  /// Inicializa todos los servicios
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // En web, los permisos se solicitan cuando se usa el micrófono
      if (!kIsWeb) {
        final permissionsGranted = await _permissionService.requestAllPermissions();
        if (!permissionsGranted) {
          _setError('Permissions not granted. Please enable microphone access.');
          return;
        }
      }

      // Inicializar servicios (en web puede fallar silenciosamente)
      try {
        await _speechService.initialize();
      } catch (e) {
        print('Speech service init warning: $e');
        // Continuar de todas formas en web
      }
      
      try {
        await _ttsService.initialize();
      } catch (e) {
        print('TTS service init warning: $e');
      }

      _isInitialized = true;
      notifyListeners();
    } catch (e) {
      _setError('Failed to initialize services: $e');
    }
  }

  /// Cambia el idioma de origen
  void setSourceLanguage(Language language) {
    if (_sourceLanguage != language) {
      _sourceLanguage = language;
      _clearTexts();
      notifyListeners();
    }
  }

  /// Cambia el idioma de destino
  void setTargetLanguage(Language language) {
    if (_targetLanguage != language) {
      _targetLanguage = language;
      _clearTexts();
      notifyListeners();
    }
  }

  /// Intercambia los idiomas de origen y destino
  void swapLanguages() {
    final temp = _sourceLanguage;
    _sourceLanguage = _targetLanguage;
    _targetLanguage = temp;
    
    // También intercambiamos los textos
    final tempText = _recognizedText;
    _recognizedText = _translatedText;
    _translatedText = tempText;
    
    notifyListeners();
  }

  /// Activa/desactiva la reproducción automática
  void toggleAutoSpeak() {
    _autoSpeak = !_autoSpeak;
    notifyListeners();
  }

  /// Inicia la escucha de voz
  Future<void> startListening() async {
    if (!_isInitialized) {
      await initialize();
      if (!_isInitialized) return;
    }

    if (_status == TranslationStatus.listening) return;

    try {
      _clearTexts();
      _setStatus(TranslationStatus.listening);

      await _speechService.startListening(
        language: _sourceLanguage,
        onResult: (text, isFinal) {
          // Ignorar mensajes de estado del servicio híbrido
          if (text.startsWith('🎤') || text.startsWith('⏳')) {
            _recognizedText = text;
            notifyListeners();
            return;
          }
          
          // Limpiar palabras duplicadas si es necesario
          final cleanedText = kIsWeb ? text : _cleanDuplicateWords(text);
          
          // Solo actualizar si el texto es diferente
          if (_recognizedText != cleanedText && cleanedText.isNotEmpty) {
            _recognizedText = cleanedText;
            notifyListeners();
          }
          
          // Solo traducir cuando es resultado final y texto nuevo
          if (isFinal && cleanedText.isNotEmpty && 
              !cleanedText.startsWith('🎤') && !cleanedText.startsWith('⏳') &&
              cleanedText != _lastFinalText && !_isTranslating) {
            _lastFinalText = cleanedText;
            _translateText(cleanedText);
          }
        },
        onComplete: () {
          if (_recognizedText.isEmpty || _recognizedText.startsWith('🎤') || _recognizedText.startsWith('⏳')) {
            _setStatus(TranslationStatus.idle);
          }
        },
      );
    } catch (e) {
      _setError('Failed to start listening: $e');
    }
  }

  /// Detiene la escucha de voz
  Future<void> stopListening() async {
    // Detectar si necesitamos transcribir en la nube (móvil o Android nativo)
    final needsCloudTranscription = !kIsWeb || _speechService.isWebMobile;
    
    if (needsCloudTranscription) {
      // Móvil (web o nativo): detener y transcribir con Deepgram
      _setStatus(TranslationStatus.translating);
      _recognizedText = '⏳ Procesando audio...';
      notifyListeners();
      
      final text = await _speechService.stopAndTranscribe(_sourceLanguage);
      
      if (text.isNotEmpty && !text.startsWith('Error')) {
        _recognizedText = text;
        notifyListeners();
        await _translateText(text);
      } else {
        _recognizedText = '';
        _setStatus(TranslationStatus.idle);
      }
    } else {
      // Web Desktop: comportamiento normal con Web Speech API
      await _speechService.stopListening();
      
      if (_recognizedText.isNotEmpty && 
          !_recognizedText.startsWith('🎤') && 
          !_recognizedText.startsWith('⏳')) {
        await _translateText(_recognizedText);
      } else {
        _setStatus(TranslationStatus.idle);
      }
    }
  }

  /// Traduce el texto
  Future<void> _translateText(String text) async {
    if (text.isEmpty || _isTranslating) return;

    try {
      _isTranslating = true;
      _setStatus(TranslationStatus.translating);

      _translatedText = await _translationService.translate(
        text: text,
        sourceLanguage: _sourceLanguage,
        targetLanguage: _targetLanguage,
      );

      // Agregar al historial
      _history.insert(0, TranslationResult(
        originalText: text,
        translatedText: _translatedText,
        sourceLanguage: _sourceLanguage.code,
        targetLanguage: _targetLanguage.code,
      ));

      // Limitar historial a 50 elementos
      if (_history.length > 50) {
        _history = _history.sublist(0, 50);
      }

      notifyListeners();

      // Reproducir automáticamente si está habilitado
      if (_autoSpeak && _translatedText.isNotEmpty) {
        await speakTranslation();
      } else {
        _setStatus(TranslationStatus.idle);
      }
    } catch (e) {
      _setError('Translation failed: $e');
    } finally {
      _isTranslating = false;
    }
  }

  /// Traduce texto ingresado manualmente
  Future<void> translateManualText(String text) async {
    if (text.isEmpty) return;
    
    _recognizedText = text;
    notifyListeners();
    
    await _translateText(text);
  }

  /// Reproduce la traducción por los altavoces
  Future<void> speakTranslation() async {
    if (_translatedText.isEmpty) return;

    try {
      _setStatus(TranslationStatus.speaking);
      await _ttsService.speak(_translatedText, _targetLanguage);
      
      // Esperar un poco y luego verificar si sigue hablando
      await Future.delayed(const Duration(milliseconds: 500));
      
      // Timeout máximo de 30 segundos
      int maxWait = 60; // 60 * 500ms = 30 segundos
      while (_ttsService.isSpeaking && maxWait > 0) {
        await Future.delayed(const Duration(milliseconds: 500));
        maxWait--;
      }
      
      _setStatus(TranslationStatus.idle);
    } catch (e) {
      print('TTS error (non-critical): $e');
      _setStatus(TranslationStatus.idle); // No mostrar error, solo volver a idle
    }
  }

  /// Reproduce el texto original
  Future<void> speakOriginal() async {
    if (_recognizedText.isEmpty) return;

    try {
      _setStatus(TranslationStatus.speaking);
      await _ttsService.speak(_recognizedText, _sourceLanguage);
      
      await Future.delayed(const Duration(milliseconds: 500));
      
      int maxWait = 60;
      while (_ttsService.isSpeaking && maxWait > 0) {
        await Future.delayed(const Duration(milliseconds: 500));
        maxWait--;
      }
      
      _setStatus(TranslationStatus.idle);
    } catch (e) {
      print('TTS error (non-critical): $e');
      _setStatus(TranslationStatus.idle);
    }
  }

  /// Detiene la reproducción de audio
  Future<void> stopSpeaking() async {
    await _ttsService.stop();
    _setStatus(TranslationStatus.idle);
  }

  /// Limpia el historial
  void clearHistory() {
    _history.clear();
    notifyListeners();
  }

  /// Limpia los textos actuales
  void _clearTexts() {
    _recognizedText = '';
    _translatedText = '';
    _errorMessage = '';
    _lastFinalText = '';
    _isTranslating = false;
  }

  /// Actualiza el estado
  void _setStatus(TranslationStatus newStatus) {
    _status = newStatus;
    _errorMessage = '';
    notifyListeners();
  }

  /// Establece un error
  void _setError(String message) {
    _status = TranslationStatus.error;
    _errorMessage = message;
    notifyListeners();
  }

  /// Limpia el error
  void clearError() {
    _errorMessage = '';
    _status = TranslationStatus.idle;
    notifyListeners();
  }

  @override
  void dispose() {
    _speechService.dispose();
    _ttsService.dispose();
    _translationService.dispose();
    super.dispose();
  }
}
