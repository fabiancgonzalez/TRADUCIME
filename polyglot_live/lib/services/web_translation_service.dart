import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/language_model.dart';
import 'translation_exception.dart';

/// Servicio de traducción para Web usando MyMemory API (gratuita)
/// Límite: 1000 palabras/día sin registro, 10000 con email
class WebTranslationService {
  static const String _baseUrl = 'https://api.mymemory.translated.net/get';
  
  // Email opcional para aumentar el límite de uso
  final String? email;
  
  WebTranslationService({this.email});

  /// Traduce el texto del idioma origen al idioma destino
  Future<String> translate({
    required String text,
    required Language sourceLanguage,
    required Language targetLanguage,
  }) async {
    if (text.isEmpty) return '';
    
    if (sourceLanguage.code == targetLanguage.code) {
      return text;
    }

    try {
      final langPair = '${sourceLanguage.code}|${targetLanguage.code}';
      
      final uri = Uri.parse(_baseUrl).replace(
        queryParameters: {
          'q': text,
          'langpair': langPair,
          if (email != null) 'de': email!,
        },
      );

      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (data['responseStatus'] == 200) {
          return data['responseData']['translatedText'] ?? text;
        } else {
          throw TranslationException(
            'Translation failed: ${data['responseDetails'] ?? 'Unknown error'}',
          );
        }
      } else {
        throw TranslationException(
          'HTTP Error: ${response.statusCode}',
        );
      }
    } catch (e) {
      if (e is TranslationException) rethrow;
      throw TranslationException('Failed to translate: $e');
    }
  }

  /// Verifica si el servicio está disponible
  Future<bool> isAvailable() async {
    try {
      final uri = Uri.parse(_baseUrl).replace(
        queryParameters: {
          'q': 'test',
          'langpair': 'en|es',
        },
      );
      
      final response = await http.get(uri);
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  void dispose() {
    // No hay recursos que liberar
  }
}
