import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

/// Resultado posible al intentar capturar o elegir evidencia fotográfica
enum MediaOutcome {
  captured,
  cancelled,
  permissionDenied,
  permissionPermanentlyDenied,
  error,
}

/// Resultado estructurado de captura de imagen
class MediaCaptureResult {
  final MediaOutcome outcome;
  final String? filePath;
  final String message;

  const MediaCaptureResult({
    required this.outcome,
    this.filePath,
    required this.message,
  });

  bool get isSuccess => outcome == MediaOutcome.captured && filePath != null;
}

/// Adaptador desacoplado de cámara y selector de imágenes para pruebas sin hardware
abstract class MediaPlatformAdapter {
  Future<PermissionStatus> getCameraPermissionStatus();
  Future<PermissionStatus> requestCameraPermission();
  Future<String?> pickImage({required ImageSource source});
  Future<bool> openAppSettingsPage();
}

/// Implementación real con permission_handler e image_picker
class DeviceMediaPlatformAdapter implements MediaPlatformAdapter {
  final ImagePicker _picker;

  DeviceMediaPlatformAdapter({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  @override
  Future<PermissionStatus> getCameraPermissionStatus() => Permission.camera.status;

  @override
  Future<PermissionStatus> requestCameraPermission() => Permission.camera.request();

  @override
  Future<String?> pickImage({required ImageSource source}) async {
    final file = await _picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1600,
      maxHeight: 1600,
    );
    return file?.path;
  }

  @override
  Future<bool> openAppSettingsPage() => openAppSettings();
}

/// Servicio de evidencia fotográfica que maneja permisos, cancelaciones y fallos sin cierres
class MediaService {
  final MediaPlatformAdapter _adapter;

  MediaService({MediaPlatformAdapter? adapter})
      : _adapter = adapter ?? DeviceMediaPlatformAdapter();

  /// Consulta el estado actual del permiso de cámara sin disparar diálogo
  Future<PermissionStatus> checkCameraPermissionStatus() {
    return _adapter.getCameraPermissionStatus();
  }

  /// Solicita permiso de cámara únicamente al tomar fotografía y maneja cancelación/denegación
  Future<MediaCaptureResult> captureFromCamera() async {
    try {
      var status = await _adapter.getCameraPermissionStatus();
      if (status.isDenied) {
        status = await _adapter.requestCameraPermission();
      }

      if (status.isPermanentlyDenied || status.isRestricted) {
        return const MediaCaptureResult(
          outcome: MediaOutcome.permissionPermanentlyDenied,
          message:
              'El acceso a la cámara está bloqueado. Habilítalo en Ajustes o elige una imagen guardada.',
        );
      }

      if (!status.isGranted && !status.isLimited) {
        return const MediaCaptureResult(
          outcome: MediaOutcome.permissionDenied,
          message:
              'Permiso de cámara denegado. Puedes reintentar, usar galería o guardar sin fotografía.',
        );
      }

      final path = await _adapter.pickImage(source: ImageSource.camera);
      if (path == null || path.trim().isEmpty) {
        return const MediaCaptureResult(
          outcome: MediaOutcome.cancelled,
          message: 'Captura con cámara cancelada por el investigador.',
        );
      }

      return MediaCaptureResult(
        outcome: MediaOutcome.captured,
        filePath: path,
        message: 'Fotografía capturada correctamente.',
      );
    } on PlatformException catch (e) {
      if (e.code == 'camera_access_denied') {
        return const MediaCaptureResult(
          outcome: MediaOutcome.permissionPermanentlyDenied,
          message: 'El sistema bloqueó el acceso a la cámara. Revisa los permisos en Ajustes.',
        );
      }
      return const MediaCaptureResult(
        outcome: MediaOutcome.error,
        message: 'No se pudo abrir la cámara en este dispositivo. Intenta desde galería.',
      );
    } catch (_) {
      return const MediaCaptureResult(
        outcome: MediaOutcome.error,
        message: 'Ocurrió un error inesperado al usar la cámara.',
      );
    }
  }

  /// Selecciona una imagen del dispositivo mediante el selector del sistema sin permisos invasivos
  Future<MediaCaptureResult> pickFromGallery() async {
    try {
      final path = await _adapter.pickImage(source: ImageSource.gallery);
      if (path == null || path.trim().isEmpty) {
        return const MediaCaptureResult(
          outcome: MediaOutcome.cancelled,
          message: 'Selección de imagen cancelada.',
        );
      }

      return MediaCaptureResult(
        outcome: MediaOutcome.captured,
        filePath: path,
        message: 'Imagen seleccionada como evidencia del hallazgo.',
      );
    } on PlatformException catch (e) {
      if (e.code == 'photo_access_denied') {
        return const MediaCaptureResult(
          outcome: MediaOutcome.permissionPermanentlyDenied,
          message: 'Acceso a fotos denegado. Habilita el permiso en Ajustes o usa otra opción.',
        );
      }
      return const MediaCaptureResult(
        outcome: MediaOutcome.error,
        message: 'No fue posible abrir la galería de imágenes.',
      );
    } catch (_) {
      return const MediaCaptureResult(
        outcome: MediaOutcome.error,
        message: 'Ocurrió un error inesperado al seleccionar la imagen.',
      );
    }
  }

  Future<bool> openAppSettingsPage() => _adapter.openAppSettingsPage();
}
