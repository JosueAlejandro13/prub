import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../characters/presentation/providers/character_di_providers.dart';
import '../../data/datasources/finding_local_data_source.dart';
import '../../data/repositories/finding_repository_impl.dart';
import '../../data/services/finding_photo_storage_service.dart';
import '../../data/services/location_service.dart';
import '../../data/services/media_service.dart';
import '../../domain/repositories/finding_repository.dart';

/// Provider de la fuente de datos local para hallazgos en campo
final findingLocalDataSourceProvider = Provider<FindingLocalDataSource>((ref) {
  final dbHelper = ref.watch(databaseHelperProvider);
  return FindingLocalDataSource(dbHelper);
});

/// Provider del servicio de almacenamiento persistente de fotografías
final findingPhotoStorageServiceProvider = Provider<FindingPhotoStorageService>((ref) {
  return FindingPhotoStorageService();
});

/// Provider del repositorio de hallazgos en campo
final findingRepositoryProvider = Provider<FindingRepository>((ref) {
  final localDataSource = ref.watch(findingLocalDataSourceProvider);
  final photoStorage = ref.watch(findingPhotoStorageServiceProvider);
  return FindingRepositoryImpl(localDataSource, photoStorage);
});

/// Provider del servicio de ubicación real y contingencias
final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

/// Provider del servicio de cámara y selector de galería
final mediaServiceProvider = Provider<MediaService>((ref) {
  return MediaService();
});
