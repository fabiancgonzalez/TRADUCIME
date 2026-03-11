import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import '../models/language_model.dart';
import 'translation_exception.dart';
export 'translation_exception.dart';

// Importación condicional para ML Kit (solo móvil)
import 'ml_kit_translation_service.dart'
    if (dart.library.html) 'ml_kit_translation_stub.dart';

/// Servicio unificado de traducción
/// Usa ML Kit en móvil (offline) y MyMemory API en web
class TranslationService {
  static const String _webApiUrl = 'https://api.mymemory.translated.net/get';
  
  late final MLKitTranslationService? _mlKitService;
  
  TranslationService() {
    if (!kIsWeb) {
      _mlKitService = MLKitTranslationService();
    } else {
      _mlKitService = null;
    }
  }

  /// Traduce usando la API web (MyMemory)
  Future<String> _translateWeb({
    required String text,
    required Language sourceLanguage,
    required Language targetLanguage,
  }) async {
    final langPair = '${sourceLanguage.code}|${targetLanguage.code}';
    
    final uri = Uri.parse(_webApiUrl).replace(
      queryParameters: {
        'q': text,
        'langpair': langPair,
      },
    );

    final response = await http.get(
      uri,
      headers: {'Accept': 'application/json'},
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
      throw TranslationException('HTTP Error: ${response.statusCode}');
    }
  }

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
      if (kIsWeb) {
        // Usar API web (MyMemory)
        return await _translateWeb(
          text: text,
          sourceLanguage: sourceLanguage,
          targetLanguage: targetLanguage,
        );
      } else {
        // Usar ML Kit en móvil
        return await _mlKitService!.translate(
          text: text,
          sourceLanguage: sourceLanguage,
          targetLanguage: targetLanguage,
        );
      }
    } catch (e) {
      print('Translation error: $e');
      throw TranslationException('Failed to translate: $e');
    }
  }

  /// Verifica si el modelo de idioma está descargado (solo móvil)
  Future<bool> isModelDownloaded(Language language) async {
    if (kIsWeb) return true;
    return await _mlKitService!.isModelDownloaded(language);
  }

  /// Descarga el modelo de idioma (solo móvil)
  Future<bool> downloadModel(Language language) async {
    if (kIsWeb) return true;
    return await _mlKitService!.downloadModel(language);
  }

  /// Elimina el modelo de idioma (solo móvil)
  Future<bool> deleteModel(Language language) async {
    if (kIsWeb) return true;
    return await _mlKitService!.deleteModel(language);
  }

  /// Obtiene la lista de modelos descargados
  Future<List<String>> getDownloadedModels() async {
    if (kIsWeb) {
      return SupportedLanguages.all.map((l) => l.code).toList();
    }
    return await _mlKitService!.getDownloadedModels();
  }

  /// Libera los recursos
  void dispose() {
    _mlKitService?.dispose();
  }
}
