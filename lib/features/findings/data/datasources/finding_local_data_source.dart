import 'package:sqflite/sqflite.dart';
import '../../../../core/storage/database_helper.dart';
import '../models/field_finding_model.dart';

/// Fuente de datos local en SQLite para hallazgos en campo aislados por investigador
class FindingLocalDataSource {
  final DatabaseHelper _dbHelper;

  FindingLocalDataSource(this._dbHelper);

  /// Inserta o actualiza un hallazgo en campo
  Future<void> saveFinding(FieldFindingModel finding) async {
    final db = await _dbHelper.database;
    await db.insert(
      'field_findings',
      finding.toSqliteMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Obtiene todos los hallazgos pertenecientes a un investigador específico
  Future<List<FieldFindingModel>> getFindingsForUser(String userPhone) async {
    final db = await _dbHelper.database;
    final records = await db.query(
      'field_findings',
      where: 'user_phone = ?',
      whereArgs: [userPhone],
      orderBy: 'created_at DESC',
    );
    return records.map(FieldFindingModel.fromSqlite).toList();
  }

  /// Obtiene un hallazgo por id asegurando pertenencia al investigador activo
  Future<FieldFindingModel?> getFindingById(String id, String userPhone) async {
    final db = await _dbHelper.database;
    final records = await db.query(
      'field_findings',
      where: 'id = ? AND user_phone = ?',
      whereArgs: [id, userPhone],
      limit: 1,
    );
    if (records.isEmpty) return null;
    return FieldFindingModel.fromSqlite(records.first);
  }

  /// Elimina un hallazgo únicamente si pertenece al investigador especificado
  Future<void> deleteFinding(String id, String userPhone) async {
    final db = await _dbHelper.database;
    await db.delete(
      'field_findings',
      where: 'id = ? AND user_phone = ?',
      whereArgs: [id, userPhone],
    );
  }
}
