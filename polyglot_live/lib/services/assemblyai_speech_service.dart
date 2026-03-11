import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import '../models/language_model.dart';

/// Servicio de transcripción en la nube usando AssemblyAI (tier gratuito disponible)
/// Más info: https://www.assemblyai.com/
class AssemblyAISpeechService {
  final AudioRecorder _recorder = AudioRecorder();
  bool _isRecording = false;
  String? _currentFilePath;
  
  // API Key de AssemblyAI - Obtener gratis en https://www.assemblyai.com/
  // IMPORTANTE: En producción, usar variables de entorno o un backend seguro
  static const String _apiKey = 'YOUR_ASSEMBLYAI_API_KEY'; // Reemplazar con tu API key
  static const String _uploadUrl = 'https://api.assemblyai.com/v2/upload';
  static const String _transcriptUrl = 'https://api.assemblyai.com/v2/transcript';
  
  bool get isRecording => _isRecording;

  /// Inicia la grabación de audio
  Future<void> startRecording() async {
    if (_isRecording) return;
    
    try {
      if (!await _recorder.hasPermission()) {
        throw Exception('Microphone permission not granted');
      }
      
      final dir = await getTemporaryDirectory();
      _currentFilePath = '${dir.path}/audio_${DateTime.now().millisecondsSinceEpoch}.wav';
      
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
    } catch (e) {
      print('Error starting recording: $e');
      rethrow;
    }
  }

  /// Detiene la grabación y transcribe
  Future<String> stopAndTranscribe(Language language) async {
    if (!_isRecording || _currentFilePath == null) {
      return '';
    }
    
    try {
      await _recorder.stop();
      _isRecording = false;
      
      final text = await _transcribeWithAssemblyAI(_currentFilePath!, language);
      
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

  /// Transcribe usando AssemblyAI
  Future<String> _transcribeWithAssemblyAI(String filePath, Language language) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return '';
      
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return '';
      
      // 1. Subir el archivo
      final uploadResponse = await http.post(
        Uri.parse(_uploadUrl),
        headers: {
          'authorization': _apiKey,
          'Content-Type': 'application/octet-stream',
        },
        body: bytes,
      ).timeout(const Duration(seconds: 60));
      
      if (uploadResponse.statusCode != 200) {
        print('Upload failed: ${uploadResponse.body}');
        return '';
      }
      
      final uploadData = jsonDecode(uploadResponse.body);
      final audioUrl = uploadData['upload_url'];
      
      // 2. Crear transcripción
      final languageCode = _getAssemblyAILanguageCode(language);
      final transcriptResponse = await http.post(
        Uri.parse(_transcriptUrl),
        headers: {
          'authorization': _apiKey,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'audio_url': audioUrl,
          'language_code': languageCode,
          'punctuate': true,
        }),
      ).timeout(const Duration(seconds: 30));
      
      if (transcriptResponse.statusCode != 200) {
        print('Transcript request failed: ${transcriptResponse.body}');
        return '';
      }
      
      final transcriptData = jsonDecode(transcriptResponse.body);
      final transcriptId = transcriptData['id'];
      
      // 3. Esperar resultado (polling)
      return await _pollForResult(transcriptId);
      
    } catch (e) {
      print('AssemblyAI transcription error: $e');
      return '';
    }
  }

  Future<String> _pollForResult(String transcriptId) async {
    const maxAttempts = 30;
    const pollInterval = Duration(seconds: 2);
    
    for (int i = 0; i < maxAttempts; i++) {
      await Future.delayed(pollInterval);
      
      final response = await http.get(
        Uri.parse('$_transcriptUrl/$transcriptId'),
        headers: {'authorization': _apiKey},
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final status = data['status'];
        
        if (status == 'completed') {
          return data['text'] ?? '';
        } else if (status == 'error') {
          print('Transcription error: ${data['error']}');
          return '';
        }
      }
    }
    
    return '';
  }

  String _getAssemblyAILanguageCode(Language language) {
    switch (language.code) {
      case 'es':
        return 'es';
      case 'en':
        return 'en';
      case 'pt':
        return 'pt';
      case 'fr':
        return 'fr';
      case 'de':
        return 'de';
      case 'it':
        return 'it';
      case 'zh':
        return 'zh';
      case 'ja':
        return 'ja';
      case 'ru':
        return 'ru';
      case 'ar':
        return 'ar';
      default:
        return 'es';
    }
  }

  Future<void> cancel() async {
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
