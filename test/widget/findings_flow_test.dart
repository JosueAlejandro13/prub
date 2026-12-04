import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:multiverse_explorers/features/auth/domain/models/researcher.dart';
import 'package:multiverse_explorers/features/auth/presentation/providers/auth_provider.dart';
import 'package:multiverse_explorers/features/characters/domain/entities/character.dart';
import 'package:multiverse_explorers/features/findings/data/services/location_service.dart';
import 'package:multiverse_explorers/features/findings/data/services/media_service.dart';
import 'package:multiverse_explorers/features/findings/domain/entities/field_finding.dart';
import 'package:multiverse_explorers/features/findings/domain/repositories/finding_repository.dart';
import 'package:multiverse_explorers/features/findings/presentation/providers/findings_di_providers.dart';
import 'package:multiverse_explorers/features/findings/presentation/screens/create_finding_screen.dart';
import 'package:multiverse_explorers/features/findings/presentation/screens/finding_detail_screen.dart';
import 'package:multiverse_explorers/features/findings/presentation/screens/findings_screen.dart';
import 'package:multiverse_explorers/features/findings/presentation/widgets/character_picker_sheet.dart';
import 'package:multiverse_explorers/features/findings/presentation/widgets/finding_location_preview.dart';
import 'package:permission_handler/permission_handler.dart';

class _FakeAuthNotifier extends AuthNotifier {
  final String phone;
  _FakeAuthNotifier(this.phone);

  @override
  AuthState build() {
    return AuthState(
      researcher: Researcher(
        phone: phone,
        token: 'test-token',
        sessionStartedAt: DateTime(2026, 12, 4),
      ),
      isLoading: false,
    );
  }
}

class _InMemoryFindingRepository implements FindingRepository {
  final List<FieldFinding> items = [];

  @override
  Future<void> deleteFinding(String id, String userPhone) async {
    items.removeWhere((f) => f.id == id && f.userPhone == userPhone);
  }

  @override
  Future<List<FieldFinding>> getFindingsForUser(String userPhone) async {
    return items.where((f) => f.userPhone == userPhone).toList();
  }

  @override
  Future<FieldFinding> saveFinding(FieldFinding finding) async {
    items.removeWhere((f) => f.id == finding.id);
    items.insert(0, finding);
    return finding;
  }
}

class _StubLocationAdapter implements LocationPlatformAdapter {
  bool serviceEnabled = false;
  LocationPermission permission = LocationPermission.denied;
  Position? position;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<Position> getCurrentPosition(Duration timeLimit) async => position!;

  @override
  Future<Position?> getLastKnownPosition() async => null;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;

  @override
  Future<LocationPermission> requestPermission() async => permission;
}

class _StubMediaAdapter implements MediaPlatformAdapter {
  PermissionStatus cameraStatus = PermissionStatus.granted;
  String? pickedPath;

  @override
  Future<PermissionStatus> getCameraPermissionStatus() async => cameraStatus;

  @override
  Future<bool> openAppSettingsPage() async => true;

  @override
  Future<String?> pickImage({required ImageSource source}) async => pickedPath;

  @override
  Future<PermissionStatus> requestCameraPermission() async => cameraStatus;
}

const _sampleCharacter = Character(
  id: 1,
  name: 'Rick Sanchez',
  status: 'Alive',
  species: 'Human',
  type: '',
  gender: 'Male',
  originName: 'Earth (C-137)',
  locationName: 'Citadel',
  image: '',
  episodeCount: 51,
);

void main() {
  testWidgets(
    'CreateFindingScreen maneja GPS desactivado y cancelación de cámara sin bloquear el guardado',
    (WidgetTester tester) async {
      final repo = _InMemoryFindingRepository();
      final locAdapter = _StubLocationAdapter()..serviceEnabled = false;
      final mediaAdapter = _StubMediaAdapter()..pickedPath = null;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authNotifierProvider.overrideWith(
              () => _FakeAuthNotifier('5511111111'),
            ),
            findingRepositoryProvider.overrideWithValue(repo),
            locationServiceProvider.overrideWithValue(
              LocationService(adapter: locAdapter),
            ),
            mediaServiceProvider.overrideWithValue(
              MediaService(adapter: mediaAdapter),
            ),
          ],
          child: const MaterialApp(
            home: CreateFindingScreen(character: _sampleCharacter),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verifica mensaje de contingencia por GPS desactivado y botón a Ajustes
      expect(find.text('Sin GPS (ubicación apagada)'), findsOneWidget);
      expect(find.text('Activar ubicación'), findsOneWidget);

      // Simula cancelar cámara
      await tester.ensureVisible(find.text('Tomar foto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tomar foto'));
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Sin foto (selección cancelada)'), findsOneWidget);

      // Agrega observaciones y guarda aun bajo contingencias
      await tester.enterText(
        find.byType(TextField),
        'Avistamiento en túnel sin señal GPS',
      );
      await tester.ensureVisible(find.text('GUARDAR HALLAZGO EN CAMPO'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('GUARDAR HALLAZGO EN CAMPO'));
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(repo.items.length, 1);
      expect(repo.items.first.userPhone, '5511111111');
      expect(
        repo.items.first.locationStatus,
        FindingLocationStatus.serviceDisabled,
      );
      expect(repo.items.first.photoStatus, FindingPhotoStatus.cancelled);
      expect(repo.items.first.notes, 'Avistamiento en túnel sin señal GPS');
    },
  );

  testWidgets(
    'CreateFindingScreen muestra acceso a Ajustes cuando el permiso está bloqueado permanentemente',
    (WidgetTester tester) async {
      final repo = _InMemoryFindingRepository();
      final locAdapter = _StubLocationAdapter()
        ..serviceEnabled = true
        ..permission = LocationPermission.deniedForever;
      final mediaAdapter = _StubMediaAdapter()
        ..cameraStatus = PermissionStatus.permanentlyDenied;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authNotifierProvider.overrideWith(
              () => _FakeAuthNotifier('5522222222'),
            ),
            findingRepositoryProvider.overrideWithValue(repo),
            locationServiceProvider.overrideWithValue(
              LocationService(adapter: locAdapter),
            ),
            mediaServiceProvider.overrideWithValue(
              MediaService(adapter: mediaAdapter),
            ),
          ],
          child: const MaterialApp(
            home: CreateFindingScreen(character: _sampleCharacter),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Sin GPS (permiso bloqueado)'), findsOneWidget);
      expect(find.text('Abrir Ajustes'), findsOneWidget);

      await tester.ensureVisible(find.text('Tomar foto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tomar foto'));
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(find.text('Abrir Ajustes de la app'), findsOneWidget);
    },
  );

  testWidgets(
    'FindingsScreen muestra únicamente los hallazgos del investigador activo',
    (WidgetTester tester) async {
      final repo = _InMemoryFindingRepository();
      await repo.saveFinding(
        FieldFinding(
          id: 'f-1',
          userPhone: '5511111111',
          characterId: 1,
          characterName: 'Rick Sanchez',
          characterStatus: 'Alive',
          characterSpecies: 'Human',
          characterImage: '',
          notes: 'Hallazgo de Investigador A',
          latitude: 19.4326,
          longitude: -99.1332,
          accuracy: 5,
          locationStatus: FindingLocationStatus.captured,
          photoStatus: FindingPhotoStatus.none,
          createdAt: DateTime(2026, 12, 4, 12, 0),
        ),
      );
      await repo.saveFinding(
        FieldFinding(
          id: 'f-2',
          userPhone: '5522222222',
          characterId: 2,
          characterName: 'Morty Smith',
          characterStatus: 'Alive',
          characterSpecies: 'Human',
          characterImage: '',
          notes: 'Hallazgo privado de B',
          locationStatus: FindingLocationStatus.denied,
          photoStatus: FindingPhotoStatus.none,
          createdAt: DateTime(2026, 12, 4, 12, 10),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authNotifierProvider.overrideWith(
              () => _FakeAuthNotifier('5511111111'),
            ),
            findingRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(home: FindingsScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        find.text('Espacio de trabajo celular: 5511111111'),
        findsOneWidget,
      );
      expect(find.text('Rick Sanchez'), findsOneWidget);
      expect(find.text('19.4326, -99.1332'), findsOneWidget);
      expect(find.text('Morty Smith'), findsNothing);
    },
  );

  testWidgets(
    'CharacterPickerSheet muestra máximo 10 tarjetas y filtra personajes desde el buscador',
    (WidgetTester tester) async {
      final characters = List.generate(
        15,
        (i) => Character(
          id: i + 1,
          name: i == 13 ? 'Personaje Objetivo 14' : 'Explorador ${i + 1}',
          status: 'Alive',
          species: 'Human',
          type: '',
          gender: 'Male',
          originName: 'Earth (C-137)',
          locationName: 'Earth',
          image: '',
          episodeCount: 10,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CharacterPickerSheet(characters: characters),
          ),
        ),
      );

      // ListView.builder solo renderiza los visibles en viewport, validamos el indicador y conteo <= 10
      expect(find.text('Mostrando 10 de 15'), findsOneWidget);
      expect(find.text('Personaje Objetivo 14'), findsNothing);

      await tester.enterText(find.byType(TextField), 'Objetivo 14');
      await tester.pumpAndSettle();

      expect(find.byType(Card), findsOneWidget);
      expect(find.text('Personaje Objetivo 14'), findsOneWidget);
    },
  );

  testWidgets(
    'FindingLocationPreview alterna entre Coord y Mapa OpenStreetMap',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: EdgeInsets.all(16),
                child: FindingLocationPreview(
                  latitude: 19.496682,
                  longitude: -99.226805,
                  accuracy: 14,
                  statusColor: Colors.green,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Coord'), findsOneWidget);
      expect(find.text('Mapa'), findsOneWidget);
      expect(find.text('Latitud: 19.496682'), findsOneWidget);
      expect(find.text('Longitud: -99.226805'), findsOneWidget);
      expect(find.byType(FlutterMap), findsNothing);

      await tester.tap(find.text('Mapa'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(FlutterMap), findsOneWidget);
      expect(find.text('Latitud: 19.496682'), findsNothing);
    },
  );

  testWidgets(
    'FindingDetailScreen ordena personaje, GPS capturado, Evidencia y Observaciones de Campo',
    (WidgetTester tester) async {
      final finding = FieldFinding(
        id: 'detail-1',
        userPhone: '5511111111',
        characterId: 1,
        characterName: 'Rick Sanchez',
        characterStatus: 'Alive',
        characterSpecies: 'Human',
        characterImage: '',
        notes: 'Observación de prueba',
        latitude: 19.4326,
        longitude: -99.1332,
        accuracy: 10,
        locationStatus: FindingLocationStatus.captured,
        photoStatus: FindingPhotoStatus.none,
        createdAt: DateTime(2026, 12, 4, 13, 15),
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(home: FindingDetailScreen(finding: finding)),
        ),
      );

      final charY = tester.getTopLeft(find.text('Human • Alive')).dy;
      final gpsY = tester.getTopLeft(find.text('GPS capturado')).dy;
      final evidenceY = tester.getTopLeft(find.text('Evidencia')).dy;
      final notesY = tester.getTopLeft(find.text('Observaciones de Campo')).dy;

      expect(charY, lessThan(gpsY));
      expect(gpsY, lessThan(evidenceY));
      expect(evidenceY, lessThan(notesY));
    },
  );
}
