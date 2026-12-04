/// Estado de captura de ubicación para un hallazgo en campo
enum FindingLocationStatus {
  captured('captured'),
  denied('denied'),
  permanentlyDenied('permanently_denied'),
  serviceDisabled('service_disabled'),
  unavailable('unavailable');

  final String dbValue;
  const FindingLocationStatus(this.dbValue);

  static FindingLocationStatus fromDbValue(String? value) {
    for (final status in FindingLocationStatus.values) {
      if (status.dbValue == value) return status;
    }
    return FindingLocationStatus.unavailable;
  }
}

/// Estado de captura o selección de evidencia fotográfica
enum FindingPhotoStatus {
  captured('captured'),
  cancelled('cancelled'),
  denied('denied'),
  none('none');

  final String dbValue;
  const FindingPhotoStatus(this.dbValue);

  static FindingPhotoStatus fromDbValue(String? value) {
    for (final status in FindingPhotoStatus.values) {
      if (status.dbValue == value) return status;
    }
    return FindingPhotoStatus.none;
  }
}

/// Entidad que representa un hallazgo en campo vinculado a un personaje e investigador
class FieldFinding {
  final String id;
  final String userPhone;
  final int characterId;
  final String characterName;
  final String characterStatus;
  final String characterSpecies;
  final String characterImage;
  final String? notes;
  final double? latitude;
  final double? longitude;
  final double? accuracy;
  final FindingLocationStatus locationStatus;
  final String? photoPath;
  final FindingPhotoStatus photoStatus;
  final DateTime createdAt;

  const FieldFinding({
    required this.id,
    required this.userPhone,
    required this.characterId,
    required this.characterName,
    required this.characterStatus,
    required this.characterSpecies,
    required this.characterImage,
    this.notes,
    this.latitude,
    this.longitude,
    this.accuracy,
    required this.locationStatus,
    this.photoPath,
    required this.photoStatus,
    required this.createdAt,
  });

  bool get hasCoordinates => latitude != null && longitude != null;
  bool get hasPhoto => photoPath != null && photoPath!.trim().isNotEmpty;

  FieldFinding copyWith({
    String? id,
    String? userPhone,
    int? characterId,
    String? characterName,
    String? characterStatus,
    String? characterSpecies,
    String? characterImage,
    String? notes,
    double? latitude,
    double? longitude,
    double? accuracy,
    FindingLocationStatus? locationStatus,
    String? photoPath,
    FindingPhotoStatus? photoStatus,
    DateTime? createdAt,
  }) {
    return FieldFinding(
      id: id ?? this.id,
      userPhone: userPhone ?? this.userPhone,
      characterId: characterId ?? this.characterId,
      characterName: characterName ?? this.characterName,
      characterStatus: characterStatus ?? this.characterStatus,
      characterSpecies: characterSpecies ?? this.characterSpecies,
      characterImage: characterImage ?? this.characterImage,
      notes: notes ?? this.notes,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      accuracy: accuracy ?? this.accuracy,
      locationStatus: locationStatus ?? this.locationStatus,
      photoPath: photoPath ?? this.photoPath,
      photoStatus: photoStatus ?? this.photoStatus,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
