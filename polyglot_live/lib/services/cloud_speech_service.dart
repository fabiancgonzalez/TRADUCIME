import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import '../models/language_model.dart';

/// Servicio de transcripción en la nube usando Google Cloud Speech-to-Text
class CloudSpeechService {
  final AudioRecorder _recorder = AudioRecorder();
  bool _isRecording = false;
  String? _currentFilePath;
  Timer? _silenceTimer;
  
  // API Key de Google Cloud Speech-to-Text
  // IMPORTANTE: En producción, usar variables de entorno o un backend seguro
  static const String _apiKey = 'YOUR_GOOGLE_CLOUD_API_KEY'; // Reemplazar con tu API key
  static const String _apiUrl = 'https://speech.googleapis.com/v1/speech:recognize';
  
  bool get isRecording => _isRecording;

  /// Inicia la grabación de audio
  Future<void> startRecording({
    required Language language,
    required Function(String text, bool isFinal) onResult,
    required Function() onComplete,
  }) async {
    if (_isRecording) return;
    
    try {
      // Verificar permisos
      if (!await _recorder.hasPermission()) {
        throw Exception('Microphone permission not granted');
      }
      
      // Obtener directorio temporal
      final dir = await getTemporaryDirectory();
      _currentFilePath = '${dir.path}/audio_${DateTime.now().millisecondsSinceEpoch}.wav';
      
      // Configurar grabación
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
          bitRate: 256000,
        ),
        path: _currentFilePath!,
      );
      
      _isRecording = true;
      
      // Timer para detectar silencio y enviar a transcribir
      _startSilenceDetection(language, onResult, onComplete);
      
    } catch (e) {
      print('Error starting recording: $e');
      rethrow;
    }
  }

  void _startSilenceDetection(
    Language language,
    Function(String text, bool isFinal) onResult,
    Function() onComplete,
  ) {
    // Cada 3 segundos de silencio, transcribir lo grabado
    _silenceTimer?.cancel();
    _silenceTimer = Timer(const Duration(seconds: 3), () async {
      if (_isRecording) {
        await _transcribeAndContinue(language, onResult, onComplete);
      }
    });
  }

  Future<void> _transcribeAndContinue(
    Language language,
    Function(String text, bool isFinal) onResult,
    Function() onComplete,
  ) async {
    if (!_isRecording || _currentFilePath == null) return;
    
    try {
      // Detener grabación temporalmente
      await _recorder.stop();
      
      // Transcribir el audio
      final text = await _transcribeAudio(_currentFilePath!, language);
      
      if (text.isNotEmpty) {
        onResult(text, true);
        onComplete();
      }
      
      // Limpiar archivo
      final file = File(_currentFilePath!);
      if (await file.exists()) {
        await file.delete();
      }
      
      _isRecording = false;
      _currentFilePath = null;
      
    } catch (e) {
      print('Error transcribing: $e');
      _isRecording = false;
    }
  }

  /// Detiene la grabación y transcribe
  Future<String> stopRecording(Language language) async {
    _silenceTimer?.cancel();
    
    if (!_isRecording || _currentFilePath == null) {
      return '';
    }
    
    try {
      await _recorder.stop();
      _isRecording = false;
      
      final text = await _transcribeAudio(_currentFilePath!, language);
      
      // Limpiar archivo
      final file = File(_currentFilePath!);
      if (await file.exists()) {
        await file.delete();
      }
      _currentFilePath = null;
      
      return text;
    } catch (e) {
      print('Error stopping recording: $e');
      _isRecording = false;
      return '';
    }
  }

  /// Transcribe el audio usando Google Cloud Speech-to-Text
  Future<String> _transcribeAudio(String filePath, Language language) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        return '';
      }
      
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        return '';
      }
      
      final base64Audio = base64Encode(bytes);
      
      // Mapear código de idioma a formato de Google Cloud
      final languageCode = _getGoogleLanguageCode(language);
      
      final requestBody = {
        'config': {
          'encoding': 'LINEAR16',
          'sampleRateHertz': 16000,
          'languageCode': languageCode,
          'enableAutomaticPunctuation': true,
          'model': 'default',
        },
        'audio': {
          'content': base64Audio,
        },
      };
      
      final response = await http.post(
        Uri.parse('$_apiUrl?key=$_apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['results'] != null && data['results'].isNotEmpty) {
          final alternatives = data['results'][0]['alternatives'];
          if (alternatives != null && alternatives.isNotEmpty) {
            return alternatives[0]['transcript'] ?? '';
          }
        }
      } else {
        print('Google Cloud Speech API error: ${response.statusCode} - ${response.body}');
      }
      
      return '';
    } catch (e) {
      print('Transcription error: $e');
      return '';
    }
  }

  String _getGoogleLanguageCode(Language language) {
    // Mapeo de códigos de idioma a formato de Google Cloud
    switch (language.code) {
      case 'es':
        return 'es-ES';
      case 'en':
        return 'en-US';
      case 'pt':
        return 'pt-BR';
      case 'fr':
        return 'fr-FR';
      case 'de':
        return 'de-DE';
      case 'it':
        return 'it-IT';
      case 'zh':
        return 'zh-CN';
      case 'ja':
        return 'ja-JP';
      case 'ru':
        return 'ru-RU';
      case 'ar':
        return 'ar-SA';
      default:
        return 'es-ES';
    }
  }

  /// Cancela la grabación
  Future<void> cancel() async {
    _silenceTimer?.cancel();
    
    if (_isRecording) {
      await _recorder.stop();
      _isRecording = false;
    }
    
    if (_currentFilePath != null) {
      final file = File(_currentFilePath!);
      if (await file.exists()) {
        await file.delete();
      }
      _currentFilePath = null;
    }
  }

  void dispose() {
    cancel();
    _recorder.dispose();
  }
}
