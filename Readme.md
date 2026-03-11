"Actúa como un desarrollador experto en Flutter y Dart. Crea el código completo para una aplicación de traducción en tiempo real llamada 'PolyGlot Live'. La aplicación debe cumplir con los siguientes requisitos técnicos y funcionales:
1. Funcionalidad Principal:
Traducción Bidireccional: Debe permitir la entrada de voz en un idioma (ej. Portugués) y devolver la traducción tanto en texto como en audio (TTS) en otro idioma (ej. Español), y viceversa.
Multidioma: Configura un selector para al menos 10 idiomas (Español, Portugués, Inglés, Francés, Alemán, Italiano, Chino, Japonés, Ruso y Árabe).
2. Stack Tecnológico Sugerido:
Usa el paquete speech_to_text para capturar la voz del usuario.
Usa el paquete flutter_tts para la síntesis de voz (Text-to-Speech).
Usa la API de Google Cloud Translation o el paquete google_mlkit_translation para el procesamiento de texto (prioriza una solución que permita uso offline si es posible).
Gestión de estados: Provider o Riverpod.
3. Interfaz de Usuario (UI):
Diseño moderno y limpio usando Material 3.
Dos tarjetas principales: una para el idioma de entrada y otra para el de salida.
Botones grandes tipo 'micrófono' para activar la escucha.
Indicadores visuales de 'Escuchando...' y 'Traduciendo...'.
4. Estructura del Código:
Separa la lógica de negocio en un servicio llamado TranslationService.
Incluye el archivo pubspec.yaml con todas las dependencias necesarias.
Configura los permisos necesarios para AndroidManifest.xml (micrófono e internet) y Info.plist de iOS.
5. Flujo de Usuario:
El usuario selecciona el par de idiomas.
Presiona el botón de micro y habla.
La app muestra el texto reconocido.
La app muestra el texto traducido y lo reproduce automáticamente por los altavoces."
Pasos adicionales para configurar tu entorno en VS Code:
Instala las extensiones: Asegúrate de tener instaladas las extensiones de Flutter y Dart en VS Code.
Crea el proyecto: Abre la terminal y ejecuta flutter create traductor_tiempo_real.
Configura las APIs: Si decides usar Google Cloud, deberás crear una cuenta en Google Cloud Console y obtener una API Key. Si prefieres algo gratuito para pruebas, el prompt sugiere ML Kit, que se ejecuta en el dispositivo.
Permisos: No olvides que para que el micrófono funcione, debes pedir permisos en tiempo de ejecución usando el paquete permission_handler. 






