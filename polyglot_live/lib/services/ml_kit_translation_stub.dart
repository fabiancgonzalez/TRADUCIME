import '../models/language_model.dart';

/// Stub para ML Kit en Web (no disponible)
/// Este archivo se usa solo cuando se compila para web
class MLKitTranslationService {
  Future<String> translate({
    required String text,
    required Language sourceLanguage,
    required Language targetLanguage,
  }) async {
    throw UnsupportedError('ML Kit is not available on web');
  }

  Future<bool> isModelDownloaded(Language language) async => false;
  Future<bool> downloadModel(Language language) async => false;
  Future<bool> deleteModel(Language language) async => false;
  Future<List<String>> getDownloadedModels() async => [];
  void dispose() {}
}
