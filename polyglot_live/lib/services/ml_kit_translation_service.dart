import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import '../models/language_model.dart';

/// Servicio de traducción usando Google ML Kit (soporte offline) - Solo móvil
class MLKitTranslationService {
  final Map<String, OnDeviceTranslator> _translators = {};
  final OnDeviceTranslatorModelManager _modelManager = 
      OnDeviceTranslatorModelManager();

  /// Obtiene el TranslateLanguage correspondiente al código de idioma
  TranslateLanguage _getTranslateLanguage(String code) {
    switch (code) {
      case 'es':
        return TranslateLanguage.spanish;
      case 'pt':
        return TranslateLanguage.portuguese;
      case 'en':
        return TranslateLanguage.english;
      case 'fr':
        return TranslateLanguage.french;
      case 'de':
        return TranslateLanguage.german;
      case 'it':
        return TranslateLanguage.italian;
      case 'zh':
        return TranslateLanguage.chinese;
      case 'ja':
        return TranslateLanguage.japanese;
      case 'ru':
        return TranslateLanguage.russian;
      case 'ar':
        return TranslateLanguage.arabic;
      default:
        return TranslateLanguage.english;
    }
  }

  /// Genera una clave única para el par de idiomas
  String _getTranslatorKey(String sourceCode, String targetCode) {
    return '${sourceCode}_$targetCode';
  }

  /// Obtiene o crea un traductor para el par de idiomas especificado
  Future<OnDeviceTranslator> _getTranslator(
    Language sourceLanguage,
    Language targetLanguage,
  ) async {
    final key = _getTranslatorKey(sourceLanguage.code, targetLanguage.code);
    
    if (_translators.containsKey(key)) {
      return _translators[key]!;
    }

    final translator = OnDeviceTranslator(
      sourceLanguage: _getTranslateLanguage(sourceLanguage.code),
      targetLanguage: _getTranslateLanguage(targetLanguage.code),
    );

    _translators[key] = translator;
    return translator;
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

    final translator = await _getTranslator(sourceLanguage, targetLanguage);
    final translatedText = await translator.translateText(text);
    return translatedText;
  }

  /// Verifica si el modelo de idioma está descargado
  Future<bool> isModelDownloaded(Language language) async {
    try {
      return await _modelManager.isModelDownloaded(
        _getTranslateLanguage(language.code).bcpCode,
      );
    } catch (e) {
      return false;
    }
  }

  /// Descarga el modelo de idioma para uso offline
  Future<bool> downloadModel(Language language) async {
    try {
      return await _modelManager.downloadModel(
        _getTranslateLanguage(language.code).bcpCode,
        isWifiRequired: false,
      );
    } catch (e) {
      print('Failed to download model: $e');
      return false;
    }
  }

  /// Elimina el modelo de idioma descargado
  Future<bool> deleteModel(Language language) async {
    try {
      return await _modelManager.deleteModel(
        _getTranslateLanguage(language.code).bcpCode,
      );
    } catch (e) {
      print('Failed to delete model: $e');
      return false;
    }
  }

  /// Obtiene la lista de modelos descargados
  Future<List<String>> getDownloadedModels() async {
    final downloadedModels = <String>[];
    for (final language in SupportedLanguages.all) {
      if (await isModelDownloaded(language)) {
        downloadedModels.add(language.code);
      }
    }
    return downloadedModels;
  }

  /// Libera los recursos de todos los traductores
  void dispose() {
    for (final translator in _translators.values) {
      translator.close();
    }
    _translators.clear();
  }
}
