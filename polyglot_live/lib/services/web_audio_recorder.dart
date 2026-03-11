// ignore_for_file: avoid_web_libraries_in_flutter
import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;
import 'dart:typed_data';
import 'package:http/http.dart' as http;

/// Grabador de audio para Web usando MediaRecorder + Deepgram
/// Esto evita el bug de Chrome Android con Web Speech API
class WebAudioRecorder {
  html.MediaRecorder? _mediaRecorder;
  html.MediaStream? _mediaStream;
  final List<html.Blob> _audioChunks = [];
  bool _isRecording = false;
  
  // Deepgram API Key
  static const String _deepgramApiKey = '83a4467864d27de2e66a03ed861db08a93c7d771';
  
  bool get isRecording => _isRecording;
  
  /// Detecta si es un móvil Android
  static bool isMobileAndroid() {
    final userAgent = html.window.navigator.userAgent.toLowerCase();
    return userAgent.contains('android') && userAgent.contains('mobile');
  }
  
  /// Detecta si es cualquier móvil
  static bool isMobile() {
    final userAgent = html.window.navigator.userAgent.toLowerCase();
    return userAgent.contains('android') || 
           userAgent.contains('iphone') || 
           userAgent.contains('ipad') ||
           userAgent.contains('mobile');
  }

  /// Inicia la grabación de audio
  Future<bool> startRecording() async {
    if (_isRecording) return true;
    
    try {
      _audioChunks.clear();
      
      // Solicitar acceso al micrófono
      _mediaStream = await html.window.navigator.mediaDevices?.getUserMedia({
        'audio': {
          'echoCancellation': true,
          'noiseSuppression': true,
          'sampleRate': 16000,
        }
      });
      
      if (_mediaStream == null) return false;
      
      // Crear MediaRecorder
      _mediaRecorder = html.MediaRecorder(_mediaStream!, {
        'mimeType': 'audio/webm;codecs=opus',
      });
      
      _mediaRecorder!.addEventListener('dataavailable', (event) {
        final blobEvent = event as html.BlobEvent;
        if (blobEvent.data != null && blobEvent.data!.size > 0) {
          _audioChunks.add(blobEvent.data!);
        }
      });
      
      _mediaRecorder!.start(1000); // Chunk cada 1 segundo
      _isRecording = true;
      
      return true;
    } catch (e) {
      print('Error starting web recording: $e');
      return false;
    }
  }

  /// Detiene la grabación y transcribe con Deepgram
  Future<String> stopAndTranscribe(String languageCode) async {
    if (!_isRecording || _mediaRecorder == null) return '';
    
    try {
      // Crear completer para esperar a que termine
      final completer = Completer<String>();
      
      _mediaRecorder!.addEventListener('stop', (event) async {
        _isRecording = false;
        
        // Combinar chunks en un blob
        if (_audioChunks.isEmpty) {
          completer.complete('');
          return;
        }
        
        final audioBlob = html.Blob(_audioChunks, 'audio/webm');
        
        // Convertir blob a bytes
        final reader = html.FileReader();
        reader.readAsArrayBuffer(audioBlob);
        
        await reader.onLoadEnd.first;
        
        final bytes = reader.result as Uint8List;
        
        if (bytes.isEmpty) {
          completer.complete('');
          return;
        }
        
        // Enviar a Deepgram
        final text = await _transcribeWithDeepgram(bytes, languageCode);
        completer.complete(text);
      });
      
      _mediaRecorder!.stop();
      
      // Detener el stream de audio
      _mediaStream?.getTracks().forEach((track) => track.stop());
      
      return await completer.future.timeout(
        const Duration(seconds: 30),
        onTimeout: () => '',
      );
      
    } catch (e) {
      print('Error stopping web recording: $e');
      _isRecording = false;
      return '';
    }
  }

  /// Transcribe usando Deepgram
  Future<String> _transcribeWithDeepgram(Uint8List audioBytes, String langCode) async {
    try {
      final response = await http.post(
        Uri.parse('https://api.deepgram.com/v1/listen?model=nova-2&language=$langCode&punctuate=true&smart_format=true'),
        headers: {
          'Authorization': 'Token $_deepgramApiKey',
          'Content-Type': 'audio/webm',
        },
        body: audioBytes,
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final results = data['results']?['channels']?[0]?['alternatives'];
        if (results != null && (results as List).isNotEmpty) {
          return results[0]['transcript'] ?? '';
        }
      } else {
        print('Deepgram error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('Deepgram transcription error: $e');
    }
    
    return '';
  }

  /// Cancela la grabación
  void cancel() {
    if (_mediaRecorder != null && _isRecording) {
      try {
        _mediaRecorder!.stop();
      } catch (_) {}
    }
    _mediaStream?.getTracks().forEach((track) => track.stop());
    _audioChunks.clear();
    _isRecording = false;
  }
  
  void dispose() {
    cancel();
  }
}
