/// Modelo que representa un idioma soportado por la aplicación
class Language {
  final String code;
  final String name;
  final String nativeName;
  final String flagEmoji;
  final String speechCode; // Código para speech_to_text
  final String ttsCode; // Código para flutter_tts

  const Language({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.flagEmoji,
    required this.speechCode,
    required this.ttsCode,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Language && runtimeType == other.runtimeType && code == other.code;

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => '$flagEmoji $nativeName';
}

/// Lista de idiomas soportados
class SupportedLanguages {
  static const Language spanish = Language(
    code: 'es',
    name: 'Spanish',
    nativeName: 'Español',
    flagEmoji: '🇪🇸',
    speechCode: 'es-ES',
    ttsCode: 'es-ES',
  );

  static const Language portuguese = Language(
    code: 'pt',
    name: 'Portuguese',
    nativeName: 'Português',
    flagEmoji: '🇧🇷',
    speechCode: 'pt-BR',
    ttsCode: 'pt-BR',
  );

  static const Language english = Language(
    code: 'en',
    name: 'English',
    nativeName: 'English',
    flagEmoji: '🇺🇸',
    speechCode: 'en-US',
    ttsCode: 'en-US',
  );

  static const Language french = Language(
    code: 'fr',
    name: 'French',
    nativeName: 'Français',
    flagEmoji: '🇫🇷',
    speechCode: 'fr-FR',
    ttsCode: 'fr-FR',
  );

  static const Language german = Language(
    code: 'de',
    name: 'German',
    nativeName: 'Deutsch',
    flagEmoji: '🇩🇪',
    speechCode: 'de-DE',
    ttsCode: 'de-DE',
  );

  static const Language italian = Language(
    code: 'it',
    name: 'Italian',
    nativeName: 'Italiano',
    flagEmoji: '🇮🇹',
    speechCode: 'it-IT',
    ttsCode: 'it-IT',
  );

  static const Language chinese = Language(
    code: 'zh',
    name: 'Chinese',
    nativeName: '中文',
    flagEmoji: '🇨🇳',
    speechCode: 'zh-CN',
    ttsCode: 'zh-CN',
  );

  static const Language japanese = Language(
    code: 'ja',
    name: 'Japanese',
    nativeName: '日本語',
    flagEmoji: '🇯🇵',
    speechCode: 'ja-JP',
    ttsCode: 'ja-JP',
  );

  static const Language russian = Language(
    code: 'ru',
    name: 'Russian',
    nativeName: 'Русский',
    flagEmoji: '🇷🇺',
    speechCode: 'ru-RU',
    ttsCode: 'ru-RU',
  );

  static const Language arabic = Language(
    code: 'ar',
    name: 'Arabic',
    nativeName: 'العربية',
    flagEmoji: '🇸🇦',
    speechCode: 'ar-SA',
    ttsCode: 'ar-SA',
  );

  static const List<Language> all = [
    spanish,
    portuguese,
    english,
    french,
    german,
    italian,
    chinese,
    japanese,
    russian,
    arabic,
  ];

  static Language getByCode(String code) {
    return all.firstWhere(
      (lang) => lang.code == code,
      orElse: () => english,
    );
  }
}
