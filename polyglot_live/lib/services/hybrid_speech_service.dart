import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import '../models/language_model.dart';
import 'web_audio_recorder_export.dart';

/// Servicio híbrido de reconocimiento de voz
/// - En Web Desktop: usa Web Speech API nativa
/// - En Web Móvil (Android/iOS): usa MediaRecorder + Deepgram
/// - En Android nativo: usa grabación de audio + Deepgram
class HybridSpeechService {
  // Para Web Desktop
  final SpeechToText _speechToText = SpeechToText();
  
  // Para Web Móvil
  WebAudioRecorder? _webRecorder;
  
  // Para Android nativo (grabación)
  AudioRecorder? _recorder;
  String? _currentFilePath;
  Timer? _recordingTimer;
  
  bool _isInitialized = false;
  bool _isListening = false;
  bool _isWebMobile = false;
  
  // Deepgram API - 200 minutos GRATIS por mes
  static const String _deepgramApiKey = '83a4467864d27de2e66a03ed861db08a93c7d771';
  
  bool get isInitialized => _isInitialized;
  bool get isListening => _isListening;
  bool get isWebMobile => _isWebMobile;

  Future<bool> initialize() async {
    if (_isInitialized) return true;
    
    try {
      if (kIsWeb) {
        // Detectar si es móvil
        _isWebMobile = WebAudioRecorder.isMobile();
        
        if (_isWebMobile) {
          // En móvil web: usar grabador web + Deepgram
          _webRecorder = WebAudioRecorder();
          _isInitialized = true;
        } else {
          // En desktop: usar Web Speech API
          _isInitialized = await _speechToText.initialize(
            onError: (error) => print('Speech error: ${error.errorMsg}'),
            onStatus: (status) => print('Speech status: $status'),
          );
        }
      } else {
        _recorder = AudioRecorder();
        _isInitialized = await _recorder!.hasPermission();
      }
      return _isInitialized;
    } catch (e) {
      print('Init error: $e');
      return false;
    }
  }

  Future<void> startListening({
    required Language language,
    required Function(String text, bool isFinal) onResult,
    required Function() onComplete,
  }) async {
    if (!_isInitialized) {
      final ok = await initialize();
      if (!ok) throw Exception('Speech not available');
    }
    
    if (_isListening) return;
    _isListening = true;
    
    if (kIsWeb) {
      if (_isWebMobile) {
        // Web Móvil: usar grabador + Deepgram
        await _startWebMobileRecording(language, onResult, onComplete);
      } else {
        // Web Desktop: usar Web Speech API
        await _startWebListening(language, onResult, onComplete);
      }
    } else {
      await _startAndroidRecording(language, onResult, onComplete);
    }
  }

  // ========== WEB MÓVIL: Graba audio y usa Deepgram ==========
  Future<void> _startWebMobileRecording(
    Language language,
    Function(String, bool) onResult,
    Function() onComplete,
  ) async {
    if (_webRecorder == null) {
      _webRecorder = WebAudioRecorder();
    }
    
    final started = await _webRecorder!.startRecording();
    if (!started) {
      _isListening = false;
      throw Exception('No se pudo iniciar la grabación');
    }
    
    // Mostrar estado
    onResult('🎤 Grabando... (toca para detener)', false);
  }

  // ========== WEB DESKTOP: Usa Web Speech API ==========
  Future<void> _startWebListening(
    Language language,
    Function(String, bool) onResult,
    Function() onComplete,
  ) async {
    String lastCleanedText = '';
    
    await _speechToText.listen(
      onResult: (SpeechRecognitionResult result) {
        final rawText = result.recognizedWords.trim();
        if (rawText.isEmpty) return;
        
        // Limpiar palabras repetidas por si acaso
        final cleanedText = _cleanRepeatedWords(rawText);
        
        if (cleanedText.isNotEmpty && cleanedText != lastCleanedText) {
          lastCleanedText = cleanedText;
          onResult(cleanedText, result.finalResult);
          if (result.finalResult) onComplete();
        }
      },
      localeId: language.speechCode,
      listenMode: ListenMode.search,
      partialResults: true,
      listenFor: const Duration(seconds: 60),
      pauseFor: const Duration(seconds: 3),
    );
  }

  /// Limpia palabras repetidas
  String _cleanRepeatedWords(String text) {
    if (text.isEmpty) return text;
    
    final words = text.split(RegExp(r'\s+'));
    if (words.length <= 1) return text;
    
    final cleaned = <String>[];
    
    for (int i = 0; i < words.length; i++) {
      final word = words[i];
      if (word.isEmpty) continue;
      
      // Contar cuántas veces aparece esta palabra consecutivamente
      int consecutiveCount = 1;
      for (int j = i + 1; j < words.length; j++) {
        if (words[j].toLowerCase() == word.toLowerCase()) {
          consecutiveCount++;
        } else {
          break;
        }
      }
      
      // Solo agregar una vez
      if (cleaned.isEmpty || cleaned.last.toLowerCase() != word.toLowerCase()) {
        cleaned.add(word);
      }
      
      // Saltar las repeticiones
      i += consecutiveCount - 1;
    }
    
    return cleaned.join(' ');
  }

  // ========== ANDROID: Graba y envía a la nube ==========
  Future<void> _startAndroidRecording(
    Language language,
    Function(String, bool) onResult,
    Function() onComplete,
  ) async {
    if (_recorder == null) return;
    
    try {
      final dir = await getTemporaryDirectory();
      _currentFilePath = '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.wav';
      
      await _recorder!.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: _currentFilePath!,
      );
      
      // Notificar que estamos "escuchando"
      onResult('🎤 Escuchando...', false);
      
      // Auto-stop después de 30 segundos
      _recordingTimer = Timer(const Duration(seconds: 30), () {
        stopListening().then((_) {
          _transcribeAndDeliver(language, onResult, onComplete);
        });
      });
      
    } catch (e) {
      print('Recording error: $e');
      _isListening = false;
      rethrow;
    }
  }

  Future<void> stopListening() async {
    _recordingTimer?.cancel();
    
    if (kIsWeb) {
      if (_isWebMobile) {
        // Web móvil: no hacemos nada aquí, se maneja en stopAndTranscribe
      } else {
        await _speechToText.stop();
      }
    } else if (_recorder != null && _isListening) {
      await _recorder!.stop();
    }
    
    _isListening = false;
  }

  /// Para Web Móvil y Android: detener y transcribir
  Future<String> stopAndTranscribe(Language language) async {
    if (!_isListening) return '';
    
    _recordingTimer?.cancel();
    
    if (kIsWeb && _isWebMobile && _webRecorder != null) {
      // Web Móvil: usar Deepgram
      _isListening = false;
      final langCode = _getDeepgramLanguageCode(language);
      return await _webRecorder!.stopAndTranscribe(langCode);
    } else if (!kIsWeb && _recorder != null) {
      // Android nativo
      await _recorder!.stop();
      _isListening = false;
      
      if (_currentFilePath == null) return '';
      
      final text = await _transcribeWithDeepgram(_currentFilePath!, language);
      
      // Limpiar
      final file = File(_currentFilePath!);
      if (await file.exists()) await file.delete();
      _currentFilePath = null;
      
      return text;
    }
    
    _isListening = false;
    return '';
  }

  Future<void> _transcribeAndDeliver(
    Language language,
    Function(String, bool) onResult,
    Function() onComplete,
  ) async {
    if (_currentFilePath == null) return;
    
    onResult('⏳ Procesando...', false);
    
    try {
      final text = await _transcribeWithDeepgram(_currentFilePath!, language);
      
      if (text.isNotEmpty) {
        onResult(text, true);
      } else {
        onResult('', true);
      }
      onComplete();
      
    } catch (e) {
      print('Transcription error: $e');
      onResult('Error al transcribir', true);
      onComplete();
    } finally {
      // Limpiar archivo
      if (_currentFilePath != null) {
        final file = File(_currentFilePath!);
        if (await file.exists()) await file.delete();
        _currentFilePath = null;
      }
    }
  }

  /// Transcribe usando Deepgram - 200 minutos GRATIS por mes
  Future<String> _transcribeWithDeepgram(String filePath, Language language) async {
    final file = File(filePath);
    if (!await file.exists()) return '';
    
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return '';
    
    final langCode = _getDeepgramLanguageCode(language);
    
    // Deepgram es mucho más simple - envía el audio directo
    final response = await http.post(
      Uri.parse('https://api.deepgram.com/v1/listen?model=nova-2&language=$langCode&punctuate=true&smart_format=true'),
      headers: {
        'Authorization': 'Token $_deepgramApiKey',
        'Content-Type': 'audio/wav',
      },
      body: bytes,
    ).timeout(const Duration(seconds: 30));
    
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final results = data['results']?['channels']?[0]?['alternatives'];
      if (results != null && (results as List).isNotEmpty) {
        return results[0]['transcript'] ?? '';
      }
    } else {
      print('Deepgram API error: ${response.statusCode}');
      print(response.body);
    }
    
    return '';
  }

  String _getDeepgramLanguageCode(Language language) {
    // Deepgram usa códigos más simples
    const codes = {
      'es': 'es', 'en': 'en', 'pt': 'pt',
      'fr': 'fr', 'de': 'de', 'it': 'it',
      'zh': 'zh', 'ja': 'ja', 'ru': 'ru', 'ar': 'ar',
    };
    return codes[language.code] ?? 'es';
  }

  Future<void> cancel() async {
    _recordingTimer?.cancel();
    if (kIsWeb) {
      if (_isWebMobile) {
        _webRecorder?.cancel();
      } else {
        await _speechToText.cancel();
      }
    } else {
      await _recorder?.stop();
      if (_currentFilePath != null) {
        final file = File(_currentFilePath!);
        if (await file.exists()) await file.delete();
        _currentFilePath = null;
      }
    }
    _isListening = false;
  }

  void dispose() {
    cancel();
    _recorder?.dispose();
  }
}
