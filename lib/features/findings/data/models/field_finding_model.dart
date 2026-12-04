import '../../domain/entities/field_finding.dart';

/// Modelo de hallazgo en campo con mapeo bidireccional hacia SQLite
class FieldFindingModel extends FieldFinding {
  const FieldFindingModel({
    required super.id,
    required super.userPhone,
    required super.characterId,
    required super.characterName,
    required super.characterStatus,
    required super.characterSpecies,
    required super.characterImage,
    super.notes,
    super.latitude,
    super.longitude,
    super.accuracy,
    required super.locationStatus,
    super.photoPath,
    required super.photoStatus,
    required super.createdAt,
  });

  factory FieldFindingModel.fromEntity(FieldFinding entity) {
    return FieldFindingModel(
      id: entity.id,
      userPhone: entity.userPhone,
      characterId: entity.characterId,
      characterName: entity.characterName,
      characterStatus: entity.characterStatus,
      characterSpecies: entity.characterSpecies,
      characterImage: entity.characterImage,
      notes: entity.notes,
      latitude: entity.latitude,
      longitude: entity.longitude,
      accuracy: entity.accuracy,
      locationStatus: entity.locationStatus,
      photoPath: entity.photoPath,
      photoStatus: entity.photoStatus,
      createdAt: entity.createdAt,
    );
  }

  factory FieldFindingModel.fromSqlite(Map<String, dynamic> map) {
    return FieldFindingModel(
      id: map['id'] as String,
      userPhone: map['user_phone'] as String,
      characterId: map['character_id'] as int,
      characterName: map['character_name'] as String,
      characterStatus: map['character_status'] as String,
      characterSpecies: map['character_species'] as String,
      characterImage: map['character_image'] as String,
      notes: map['notes'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      accuracy: (map['accuracy'] as num?)?.toDouble(),
      locationStatus: FindingLocationStatus.fromDbValue(map['location_status'] as String?),
      photoPath: map['photo_path'] as String?,
      photoStatus: FindingPhotoStatus.fromDbValue(map['photo_status'] as String?),
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toSqliteMap() {
    return {
      'id': id,
      'user_phone': userPhone,
      'character_id': characterId,
      'character_name': characterName,
      'character_status': characterStatus,
      'character_species': characterSpecies,
      'character_image': characterImage,
      'notes': notes,
      'latitude': latitude,
      'longitude': longitude,
      'accuracy': accuracy,
      'location_status': locationStatus.dbValue,
      'photo_path': photoPath,
      'photo_status': photoStatus.dbValue,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
