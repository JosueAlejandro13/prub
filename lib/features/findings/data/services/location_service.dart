import 'dart:async';
import 'package:geolocator/geolocator.dart';
import '../../domain/entities/field_finding.dart';

/// Resultado de un intento de captura de ubicación con manejo de contingencias
class LocationCaptureResult {
  final double? latitude;
  final double? longitude;
  final double? accuracy;
  final FindingLocationStatus status;
  final String message;
  final bool isFromCache;

  const LocationCaptureResult({
    this.latitude,
    this.longitude,
    this.accuracy,
    required this.status,
    required this.message,
    this.isFromCache = false,
  });

  bool get hasCoordinates => latitude != null && longitude != null;
}

/// Estado actual del GPS y permiso de ubicación sin disparar diálogo del sistema
enum LocationAccessState {
  granted,
  denied,
  permanentlyDenied,
  serviceDisabled,
}

/// Adaptador desacoplado sobre Geolocator para facilitar pruebas unitarias sin hardware
abstract class LocationPlatformAdapter {
  Future<bool> isLocationServiceEnabled();
  Future<LocationPermission> checkPermission();
  Future<LocationPermission> requestPermission();
  Future<Position> getCurrentPosition(Duration timeLimit);
  Future<Position?> getLastKnownPosition();
  Future<bool> openLocationSettings();
  Future<bool> openAppSettings();
}

/// Implementación real usando el plugin Geolocator
class GeolocatorPlatformAdapter implements LocationPlatformAdapter {
  @override
  Future<bool> isLocationServiceEnabled() => Geolocator.isLocationServiceEnabled();

  @override
  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();

  @override
  Future<LocationPermission> requestPermission() => Geolocator.requestPermission();

  @override
  Future<Position> getCurrentPosition(Duration timeLimit) {
    return Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: timeLimit,
      ),
    );
  }

  @override
  Future<Position?> getLastKnownPosition() => Geolocator.getLastKnownPosition();

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}

/// Servicio encargado de obtener ubicación real del dispositivo y resolver contingencias
class LocationService {
  final LocationPlatformAdapter _adapter;
  final Duration timeout;

  LocationService({
    LocationPlatformAdapter? adapter,
    this.timeout = const Duration(seconds: 12),
  }) : _adapter = adapter ?? GeolocatorPlatformAdapter();

  /// Verifica el estado actual de GPS y permisos sin lanzar prompt al usuario
  Future<LocationAccessState> checkAccessState() async {
    final serviceEnabled = await _adapter.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return LocationAccessState.serviceDisabled;
    }

    final permission = await _adapter.checkPermission();
    if (permission == LocationPermission.deniedForever) {
      return LocationAccessState.permanentlyDenied;
    }
    if (permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always) {
      return LocationAccessState.granted;
    }
    return LocationAccessState.denied;
  }

  /// Solicita permiso de ubicación solo cuando es necesario y captura coordenadas reales
  Future<LocationCaptureResult> captureCurrentLocation() async {
    try {
      final serviceEnabled = await _adapter.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationCaptureResult(
          status: FindingLocationStatus.serviceDisabled,
          message:
              'La ubicación del dispositivo está desactivada. Actívala en Ajustes o guarda el hallazgo sin coordenadas.',
        );
      }

      var permission = await _adapter.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await _adapter.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return const LocationCaptureResult(
          status: FindingLocationStatus.denied,
          message:
              'Permiso de ubicación denegado. Puedes reintentar o guardar el hallazgo registrando la contingencia.',
        );
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationCaptureResult(
          status: FindingLocationStatus.permanentlyDenied,
          message:
              'El permiso de ubicación está bloqueado permanentemente. Habilítalo desde Ajustes de la aplicación.',
        );
      }

      try {
        final position = await _adapter.getCurrentPosition(timeout);
        return LocationCaptureResult(
          latitude: position.latitude,
          longitude: position.longitude,
          accuracy: position.accuracy,
          status: FindingLocationStatus.captured,
          message: 'Ubicación capturada con precisión de ${position.accuracy.toStringAsFixed(0)} m.',
        );
      } on TimeoutException {
        final lastKnown = await _adapter.getLastKnownPosition();
        if (lastKnown != null) {
          return LocationCaptureResult(
            latitude: lastKnown.latitude,
            longitude: lastKnown.longitude,
            accuracy: lastKnown.accuracy,
            status: FindingLocationStatus.captured,
            isFromCache: true,
            message:
                'Señal GPS lenta; se recuperó la última ubicación conocida del dispositivo.',
          );
        }
        return const LocationCaptureResult(
          status: FindingLocationStatus.unavailable,
          message:
              'Tiempo de espera agotado al obtener señal GPS. Puedes reintentar o guardar sin coordenadas.',
        );
      } on LocationServiceDisabledException {
        return const LocationCaptureResult(
          status: FindingLocationStatus.serviceDisabled,
          message:
              'La ubicación se desactivó durante la captura. Actívala para obtener coordenadas reales.',
        );
      } on PermissionDeniedException {
        return const LocationCaptureResult(
          status: FindingLocationStatus.denied,
          message: 'El acceso a la ubicación fue revocado durante la captura.',
        );
      }
    } catch (_) {
      return const LocationCaptureResult(
        status: FindingLocationStatus.unavailable,
        message:
            'No fue posible obtener la ubicación en este momento. Puedes guardar el hallazgo sin coordenadas.',
      );
    }
  }

  Future<bool> openLocationSettings() => _adapter.openLocationSettings();

  Future<bool> openAppSettings() => _adapter.openAppSettings();
}
