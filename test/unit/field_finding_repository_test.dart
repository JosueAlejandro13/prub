import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiverse_explorers/core/storage/database_helper.dart';
import 'package:multiverse_explorers/features/findings/data/datasources/finding_local_data_source.dart';
import 'package:multiverse_explorers/features/findings/data/models/field_finding_model.dart';
import 'package:multiverse_explorers/features/findings/data/repositories/finding_repository_impl.dart';
import 'package:multiverse_explorers/features/findings/data/services/finding_photo_storage_service.dart';
import 'package:multiverse_explorers/features/findings/domain/entities/field_finding.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('FieldFinding persistence and multi-tenant isolation', () {
    late Directory tempRootDir;
    late Directory docsDir;
    late DatabaseHelper dbHelper;
    late FindingPhotoStorageService photoStorage;
    late FindingRepositoryImpl repository;

    setUp(() async {
      tempRootDir = await Directory.systemTemp.createTemp('multiverse_findings_test_');
      docsDir = Directory(p.join(tempRootDir.path, 'docs'));
      await docsDir.create(recursive: true);

      final dbFilePath = p.join(tempRootDir.path, 'test_findings.db');
      dbHelper = DatabaseHelper(dbPathOverride: dbFilePath);
      photoStorage = FindingPhotoStorageService(directoryProvider: () async => docsDir);
      final localDataSource = FindingLocalDataSource(dbHelper);
      repository = FindingRepositoryImpl(localDataSource, photoStorage);
    });

    tearDown(() async {
      await dbHelper.close();
      if (await tempRootDir.exists()) {
        await tempRootDir.delete(recursive: true);
      }
    });

    test('FieldFindingModel serializa y reconstruye estados con y sin contingencia', () {
      final now = DateTime(2026, 12, 4, 12, 30);
      final model = FieldFindingModel(
        id: 'finding-1',
        userPhone: '5511111111',
        characterId: 1,
        characterName: 'Rick Sanchez',
        characterStatus: 'Alive',
        characterSpecies: 'Human',
        characterImage: 'https://example.com/rick.png',
        notes: 'Avistado cerca del portal',
        latitude: 19.4326,
        longitude: -99.1332,
        accuracy: 8.5,
        locationStatus: FindingLocationStatus.captured,
        photoPath: '/tmp/photo.jpg',
        photoStatus: FindingPhotoStatus.captured,
        createdAt: now,
      );

      final map = model.toSqliteMap();
      final restored = FieldFindingModel.fromSqlite(map);

      expect(restored.id, 'finding-1');
      expect(restored.userPhone, '5511111111');
      expect(restored.latitude, 19.4326);
      expect(restored.longitude, -99.1332);
      expect(restored.locationStatus, FindingLocationStatus.captured);
      expect(restored.photoStatus, FindingPhotoStatus.captured);
      expect(restored.createdAt, now);

      final fallbackModel = FieldFindingModel.fromSqlite({
        'id': 'finding-2',
        'user_phone': '5511111111',
        'character_id': 2,
        'character_name': 'Morty Smith',
        'character_status': 'Alive',
        'character_species': 'Human',
        'character_image': 'https://example.com/morty.png',
        'notes': null,
        'latitude': null,
        'longitude': null,
        'accuracy': null,
        'location_status': 'service_disabled',
        'photo_path': null,
        'photo_status': 'cancelled',
        'created_at': now.toIso8601String(),
      });

      expect(fallbackModel.hasCoordinates, false);
      expect(fallbackModel.hasPhoto, false);
      expect(fallbackModel.locationStatus, FindingLocationStatus.serviceDisabled);
      expect(fallbackModel.photoStatus, FindingPhotoStatus.cancelled);
    });

    test('persiste la foto en almacenamiento interno aunque el archivo temporal sea eliminado', () async {
      final tempCapture = File(p.join(tempRootDir.path, 'camera_cache.jpg'));
      await tempCapture.writeAsBytes([1, 2, 3, 4, 5]);

      final finding = FieldFinding(
        id: 'f-photo-1',
        userPhone: '5511111111',
        characterId: 1,
        characterName: 'Rick Sanchez',
        characterStatus: 'Alive',
        characterSpecies: 'Human',
        characterImage: 'https://example.com/rick.png',
        notes: 'Evidencia en campo',
        latitude: 19.4326,
        longitude: -99.1332,
        accuracy: 10.0,
        locationStatus: FindingLocationStatus.captured,
        photoPath: tempCapture.path,
        photoStatus: FindingPhotoStatus.captured,
        createdAt: DateTime(2026, 12, 4, 12, 0),
      );

      final saved = await repository.saveFinding(finding);

      // Simulamos limpieza del caché temporal de cámara del sistema operativo
      await tempCapture.delete();

      expect(saved.photoPath, isNotNull);
      expect(saved.photoPath, isNot(tempCapture.path));
      expect(File(saved.photoPath!).existsSync(), true);

      final loaded = await repository.getFindingsForUser('5511111111');
      expect(loaded.length, 1);
      expect(loaded.first.photoPath, saved.photoPath);
    });

    test('aisla los hallazgos por investigador y protege contra borrado cruzado', () async {
      const phoneA = '5511111111';
      const phoneB = '5522222222';

      await repository.saveFinding(
        FieldFinding(
          id: 'f-a1',
          userPhone: phoneA,
          characterId: 1,
          characterName: 'Rick Sanchez',
          characterStatus: 'Alive',
          characterSpecies: 'Human',
          characterImage: 'https://example.com/rick.png',
          locationStatus: FindingLocationStatus.denied,
          photoStatus: FindingPhotoStatus.none,
          createdAt: DateTime(2026, 12, 4, 10, 0),
        ),
      );
      await repository.saveFinding(
        FieldFinding(
          id: 'f-a2',
          userPhone: phoneA,
          characterId: 1,
          characterName: 'Rick Sanchez',
          characterStatus: 'Alive',
          characterSpecies: 'Human',
          characterImage: 'https://example.com/rick.png',
          locationStatus: FindingLocationStatus.captured,
          latitude: 19.4,
          longitude: -99.1,
          photoStatus: FindingPhotoStatus.none,
          createdAt: DateTime(2026, 12, 4, 11, 0),
        ),
      );
      await repository.saveFinding(
        FieldFinding(
          id: 'f-b1',
          userPhone: phoneB,
          characterId: 2,
          characterName: 'Morty Smith',
          characterStatus: 'Alive',
          characterSpecies: 'Human',
          characterImage: 'https://example.com/morty.png',
          locationStatus: FindingLocationStatus.serviceDisabled,
          photoStatus: FindingPhotoStatus.cancelled,
          createdAt: DateTime(2026, 12, 4, 12, 0),
        ),
      );

      final findingsA = await repository.getFindingsForUser(phoneA);
      final findingsB = await repository.getFindingsForUser(phoneB);

      expect(findingsA.length, 2);
      expect(findingsA.first.id, 'f-a2'); // Ordenado del más reciente al más antiguo
      expect(findingsB.length, 1);
      expect(findingsB.first.id, 'f-b1');

      // Investigador B no puede eliminar el hallazgo de Investigador A
      await repository.deleteFinding('f-a1', phoneB);
      expect((await repository.getFindingsForUser(phoneA)).length, 2);

      // Investigador A sí puede eliminar su propio hallazgo
      await repository.deleteFinding('f-a1', phoneA);
      expect((await repository.getFindingsForUser(phoneA)).length, 1);
    });
  });
}
