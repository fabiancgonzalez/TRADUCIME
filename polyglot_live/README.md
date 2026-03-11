# PolyGlot Live

Una aplicación de traducción en tiempo real con reconocimiento de voz y síntesis de texto para Flutter.

## Características

- 🎤 **Reconocimiento de Voz**: Habla en tu idioma y la app transcribe automáticamente
- 🔄 **Traducción Bidireccional**: Traduce entre 10 idiomas diferentes
- 🔊 **Síntesis de Voz (TTS)**: Escucha la traducción en el idioma destino
- 📱 **Interfaz Moderna**: Diseño Material 3 limpio y moderno
- 📶 **Soporte Offline**: Usa Google ML Kit para traducción sin conexión

## Idiomas Soportados

- 🇪🇸 Español
- 🇧🇷 Portugués
- 🇺🇸 Inglés
- 🇫🇷 Francés
- 🇩🇪 Alemán
- 🇮🇹 Italiano
- 🇨🇳 Chino
- 🇯🇵 Japonés
- 🇷🇺 Ruso
- 🇸🇦 Árabe

## Instalación

### Requisitos Previos

- Flutter SDK 3.2.0 o superior
- Dart SDK 3.2.0 o superior
- Android Studio / Xcode para desarrollo móvil

### Pasos de Instalación

1. **Clona o copia el proyecto**

2. **Instala las dependencias**
   ```bash
   cd polyglot_live
   flutter pub get
   ```

3. **Ejecuta la aplicación**
   ```bash
   flutter run
   ```

## Configuración

### Android

Los permisos ya están configurados en `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.RECORD_AUDIO"/>
```

### iOS

Los permisos están en `ios/Runner/Info.plist`:

```xml
<key>NSMicrophoneUsageDescription</key>
<string>PolyGlot Live needs access to your microphone...</string>
<key>NSSpeechRecognitionUsageDescription</key>
<string>PolyGlot Live uses speech recognition...</string>
```

## Arquitectura del Proyecto

```
lib/
├── main.dart                 # Punto de entrada
├── models/                   # Modelos de datos
│   ├── language_model.dart   # Modelo de idioma
│   └── translation_result.dart
├── providers/                # Gestión de estado
│   └── translation_provider.dart
├── screens/                  # Pantallas
│   └── home_screen.dart
├── services/                 # Lógica de negocio
│   ├── speech_recognition_service.dart
│   ├── text_to_speech_service.dart
│   ├── translation_service.dart
│   └── permission_service.dart
├── theme/                    # Temas y estilos
│   └── app_theme.dart
└── widgets/                  # Componentes reutilizables
    ├── language_card.dart
    ├── language_selector.dart
    ├── microphone_button.dart
    └── status_indicator.dart
```

## Flujo de Usuario

1. **Selecciona idiomas**: Elige el idioma de origen y destino
2. **Habla**: Presiona el botón de micrófono y habla
3. **Visualiza**: Ve el texto reconocido en la tarjeta de origen
4. **Escucha**: La traducción se muestra y reproduce automáticamente

## Dependencias Principales

| Paquete | Versión | Uso |
|---------|---------|-----|
| provider | ^6.1.1 | Gestión de estado |
| speech_to_text | ^6.6.0 | Reconocimiento de voz |
| flutter_tts | ^3.8.5 | Síntesis de voz |
| google_mlkit_translation | ^0.11.0 | Traducción (offline) |
| permission_handler | ^11.1.0 | Permisos |
| flutter_animate | ^4.3.0 | Animaciones |
| google_fonts | ^6.1.0 | Tipografías |
| avatar_glow | ^3.0.1 | Efecto glow |

## Licencia

MIT License

## Contribuir

Las contribuciones son bienvenidas. Por favor, abre un issue primero para discutir cambios importantes.
