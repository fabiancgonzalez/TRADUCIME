import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:permission_handler/permission_handler.dart';

/// Servicio para manejar permisos de la aplicación
class PermissionService {
  /// Solicita permiso de micrófono
  Future<bool> requestMicrophonePermission() async {
    // En web, los permisos se manejan automáticamente por el navegador
    if (kIsWeb) return true;
    
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  /// Verifica si el permiso de micrófono está concedido
  Future<bool> isMicrophonePermissionGranted() async {
    if (kIsWeb) return true;
    return await Permission.microphone.isGranted;
  }

  /// Solicita permiso de reconocimiento de voz (iOS solamente)
  Future<bool> requestSpeechPermission() async {
    // En web no existe este permiso, el navegador lo maneja automáticamente
    if (kIsWeb) return true;
    
    try {
      final status = await Permission.speech.request();
      return status.isGranted;
    } catch (e) {
      // Si no está soportado, retornar true (no es necesario)
      return true;
    }
  }

  /// Verifica si el permiso de reconocimiento de voz está concedido
  Future<bool> isSpeechPermissionGranted() async {
    if (kIsWeb) return true;
    
    try {
      return await Permission.speech.isGranted;
    } catch (e) {
      return true;
    }
  }

  /// Solicita todos los permisos necesarios
  Future<bool> requestAllPermissions() async {
    // En web, los permisos los maneja el navegador cuando se usa el micrófono
    if (kIsWeb) return true;
    
    final microphoneGranted = await requestMicrophonePermission();
    final speechGranted = await requestSpeechPermission();
    
    return microphoneGranted && speechGranted;
  }

  /// Verifica si todos los permisos necesarios están concedidos
  Future<bool> areAllPermissionsGranted() async {
    if (kIsWeb) return true;
    
    final microphoneGranted = await isMicrophonePermissionGranted();
    final speechGranted = await isSpeechPermissionGranted();
    
    return microphoneGranted && speechGranted;
  }

  /// Abre la configuración de la aplicación para que el usuario
  /// pueda conceder permisos manualmente
  Future<bool> openSettings() async {
    if (kIsWeb) return false;
    return await openAppSettings();
  }
}
