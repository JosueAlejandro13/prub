import '../entities/field_finding.dart';

/// Contrato de persistencia y consulta de hallazgos en campo
abstract class FindingRepository {
  /// Obtiene todos los hallazgos registrados por un investigador ordenados del más reciente al más antiguo
  Future<List<FieldFinding>> getFindingsForUser(String userPhone);

  /// Guarda un hallazgo en campo (persiste la evidencia fotográfica en almacenamiento interno si existe)
  Future<FieldFinding> saveFinding(FieldFinding finding);

  /// Elimina un hallazgo del investigador y limpia su evidencia fotográfica local
  Future<void> deleteFinding(String id, String userPhone);
}
