import '../../domain/entities/field_finding.dart';
import '../../domain/repositories/finding_repository.dart';
import '../datasources/finding_local_data_source.dart';
import '../models/field_finding_model.dart';
import '../services/finding_photo_storage_service.dart';

/// Implementación local del repositorio de hallazgos en campo
class FindingRepositoryImpl implements FindingRepository {
  final FindingLocalDataSource _localDataSource;
  final FindingPhotoStorageService _photoStorageService;

  FindingRepositoryImpl(this._localDataSource, this._photoStorageService);

  @override
  Future<List<FieldFinding>> getFindingsForUser(String userPhone) async {
    return _localDataSource.getFindingsForUser(userPhone);
  }

  @override
  Future<FieldFinding> saveFinding(FieldFinding finding) async {
    var findingToPersist = finding;

    if (finding.hasPhoto) {
      final persistedPath = await _photoStorageService.persistPhoto(
        sourcePath: finding.photoPath!,
        userPhone: finding.userPhone,
        findingId: finding.id,
      );
      findingToPersist = finding.copyWith(
        photoPath: persistedPath,
        photoStatus: FindingPhotoStatus.captured,
      );
    }

    final model = FieldFindingModel.fromEntity(findingToPersist);
    await _localDataSource.saveFinding(model);
    return model;
  }

  @override
  Future<void> deleteFinding(String id, String userPhone) async {
    final existing = await _localDataSource.getFindingById(id, userPhone);
    await _localDataSource.deleteFinding(id, userPhone);
    if (existing != null) {
      await _photoStorageService.deletePhotoIfExists(existing.photoPath);
    }
  }
}
