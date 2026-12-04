import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:multiverse_explorers/features/findings/data/services/location_service.dart';
import 'package:multiverse_explorers/features/findings/data/services/media_service.dart';
import 'package:multiverse_explorers/features/findings/domain/entities/field_finding.dart';
import 'package:permission_handler/permission_handler.dart';

class FakeLocationAdapter implements LocationPlatformAdapter {
  bool serviceEnabled = true;
  LocationPermission permission = LocationPermission.whileInUse;
  LocationPermission permissionAfterRequest = LocationPermission.whileInUse;
  Position? position;
  Position? lastKnownPosition;
  Object? positionError;
  bool openedLocationSettings = false;
  bool openedAppSettings = false;
  int requestCount = 0;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async {
    requestCount++;
    permission = permissionAfterRequest;
    return permission;
  }

  @override
  Future<Position> getCurrentPosition(Duration timeLimit) async {
    if (positionError != null) throw positionError!;
    return position!;
  }

  @override
  Future<Position?> getLastKnownPosition() async => lastKnownPosition;

  @override
  Future<bool> openLocationSettings() async {
    openedLocationSettings = true;
    return true;
  }

  @override
  Future<bool> openAppSettings() async {
    openedAppSettings = true;
    return true;
  }
}

class FakeMediaAdapter implements MediaPlatformAdapter {
  PermissionStatus cameraStatus = PermissionStatus.granted;
  PermissionStatus cameraStatusAfterRequest = PermissionStatus.granted;
  String? pickedPath;
  Object? pickError;
  int cameraRequestCount = 0;
  bool openedSettings = false;

  @override
  Future<PermissionStatus> getCameraPermissionStatus() async => cameraStatus;

  @override
  Future<PermissionStatus> requestCameraPermission() async {
    cameraRequestCount++;
    cameraStatus = cameraStatusAfterRequest;
    return cameraStatus;
  }

  @override
  Future<String?> pickImage({required ImageSource source}) async {
    if (pickError != null) throw pickError!;
    return pickedPath;
  }

  @override
  Future<bool> openAppSettingsPage() async {
    openedSettings = true;
    return true;
  }
}

Position _makePosition(double lat, double lng, {double accuracy = 10.0}) {
  return Position(
    longitude: lng,
    latitude: lat,
    timestamp: DateTime(2026, 12, 4, 12, 0),
    accuracy: accuracy,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );
}

void main() {
  group('LocationService contingencies', () {
    late FakeLocationAdapter adapter;
    late LocationService service;

    setUp(() {
      adapter = FakeLocationAdapter();
      service = LocationService(adapter: adapter);
    });

    test('captura coordenadas cuando el servicio y permiso están concedidos', () async {
      adapter.position = _makePosition(19.4326, -99.1332, accuracy: 6.4);

      final result = await service.captureCurrentLocation();

      expect(result.status, FindingLocationStatus.captured);
      expect(result.hasCoordinates, true);
      expect(result.latitude, 19.4326);
      expect(result.longitude, -99.1332);
      expect(result.accuracy, 6.4);
      expect(result.isFromCache, false);
    });

    test('detecta ubicación desactivada sin solicitar permiso innecesariamente', () async {
      adapter.serviceEnabled = false;

      final result = await service.captureCurrentLocation();

      expect(result.status, FindingLocationStatus.serviceDisabled);
      expect(result.hasCoordinates, false);
      expect(adapter.requestCount, 0);
    });

    test('maneja permiso denegado temporalmente sin lanzar excepción', () async {
      adapter.permission = LocationPermission.denied;
      adapter.permissionAfterRequest = LocationPermission.denied;

      final result = await service.captureCurrentLocation();

      expect(result.status, FindingLocationStatus.denied);
      expect(result.hasCoordinates, false);
      expect(adapter.requestCount, 1);
    });

    test('maneja permiso denegado permanentemente', () async {
      adapter.permission = LocationPermission.deniedForever;

      final result = await service.captureCurrentLocation();

      expect(result.status, FindingLocationStatus.permanentlyDenied);
      expect(result.hasCoordinates, false);
      expect(adapter.requestCount, 0);
    });

    test('ante TimeoutException recupera última ubicación conocida si existe', () async {
      adapter.positionError = TimeoutException('GPS timeout');
      adapter.lastKnownPosition = _makePosition(20.6597, -103.3496, accuracy: 25.0);

      final result = await service.captureCurrentLocation();

      expect(result.status, FindingLocationStatus.captured);
      expect(result.isFromCache, true);
      expect(result.latitude, 20.6597);
    });

    test('ante TimeoutException sin caché retorna estado unavailable sin crashear', () async {
      adapter.positionError = TimeoutException('GPS timeout');
      adapter.lastKnownPosition = null;

      final result = await service.captureCurrentLocation();

      expect(result.status, FindingLocationStatus.unavailable);
      expect(result.hasCoordinates, false);
    });

    test('checkAccessState refleja cambios cuando el usuario habilita permisos en Ajustes', () async {
      adapter.serviceEnabled = true;
      adapter.permission = LocationPermission.deniedForever;
      expect(await service.checkAccessState(), LocationAccessState.permanentlyDenied);

      adapter.permission = LocationPermission.whileInUse;
      expect(await service.checkAccessState(), LocationAccessState.granted);
    });
  });

  group('MediaService contingencies', () {
    late FakeMediaAdapter adapter;
    late MediaService service;

    setUp(() {
      adapter = FakeMediaAdapter();
      service = MediaService(adapter: adapter);
    });

    test('captura fotografía con cámara cuando el permiso es concedido', () async {
      adapter.cameraStatus = PermissionStatus.denied;
      adapter.cameraStatusAfterRequest = PermissionStatus.granted;
      adapter.pickedPath = '/tmp/captured_evidence.jpg';

      final result = await service.captureFromCamera();

      expect(result.isSuccess, true);
      expect(result.outcome, MediaOutcome.captured);
      expect(result.filePath, '/tmp/captured_evidence.jpg');
      expect(adapter.cameraRequestCount, 1);
    });

    test('maneja denegación temporal de permiso de cámara', () async {
      adapter.cameraStatus = PermissionStatus.denied;
      adapter.cameraStatusAfterRequest = PermissionStatus.denied;

      final result = await service.captureFromCamera();

      expect(result.isSuccess, false);
      expect(result.outcome, MediaOutcome.permissionDenied);
    });

    test('maneja permiso de cámara denegado permanentemente', () async {
      adapter.cameraStatus = PermissionStatus.permanentlyDenied;

      final result = await service.captureFromCamera();

      expect(result.isSuccess, false);
      expect(result.outcome, MediaOutcome.permissionPermanentlyDenied);
      expect(adapter.cameraRequestCount, 0);
    });

    test('maneja cancelación del usuario en cámara sin error', () async {
      adapter.cameraStatus = PermissionStatus.granted;
      adapter.pickedPath = null;

      final result = await service.captureFromCamera();

      expect(result.isSuccess, false);
      expect(result.outcome, MediaOutcome.cancelled);
    });

    test('maneja cancelación del usuario en galería sin error', () async {
      adapter.pickedPath = null;

      final result = await service.pickFromGallery();

      expect(result.isSuccess, false);
      expect(result.outcome, MediaOutcome.cancelled);
    });

    test('selecciona imagen desde galería exitosamente', () async {
      adapter.pickedPath = '/storage/emulated/0/DCIM/sample.jpg';

      final result = await service.pickFromGallery();

      expect(result.isSuccess, true);
      expect(result.outcome, MediaOutcome.captured);
      expect(result.filePath, '/storage/emulated/0/DCIM/sample.jpg');
    });

    test('captura PlatformException de cámara sin cierres inesperados', () async {
      adapter.cameraStatus = PermissionStatus.granted;
      adapter.pickError = PlatformException(code: 'camera_access_denied');

      final result = await service.captureFromCamera();

      expect(result.isSuccess, false);
      expect(result.outcome, MediaOutcome.permissionPermanentlyDenied);
    });
  });
}
