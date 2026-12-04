import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Servicio que copia y administra evidencias fotográficas dentro del almacenamiento interno de la app
class FindingPhotoStorageService {
  final Future<Directory> Function() _directoryProvider;

  FindingPhotoStorageService({Future<Directory> Function()? directoryProvider})
      : _directoryProvider = directoryProvider ?? getApplicationDocumentsDirectory;

  /// Copia una imagen capturada o seleccionada a un directorio privado aislado por investigador
  Future<String> persistPhoto({
    required String sourcePath,
    required String userPhone,
    required String findingId,
  }) async {
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) {
      throw const FileSystemException('El archivo de imagen origen no existe.');
    }

    final rootDir = await _directoryProvider();
    final safePhone = userPhone.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final safeFindingId = findingId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final targetDir = Directory(p.join(rootDir.path, 'findings', safePhone));
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    final rawExt = p.extension(sourcePath).toLowerCase();
    final ext = rawExt.isEmpty ? '.jpg' : rawExt;
    final targetPath = p.join(targetDir.path, '$safeFindingId$ext');

    if (p.normalize(sourcePath) == p.normalize(targetPath)) {
      return targetPath;
    }

    final copiedFile = await sourceFile.copy(targetPath);
    return copiedFile.path;
  }

  /// Elimina de disco una fotografía local si existe
  Future<void> deletePhotoIfExists(String? photoPath) async {
    if (photoPath == null || photoPath.trim().isEmpty) return;
    try {
      final file = File(photoPath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignora fallos no críticos al limpiar archivos huérfanos
    }
  }

  /// Verifica si el archivo de fotografía existe localmente
  bool photoExistsSync(String? photoPath) {
    if (photoPath == null || photoPath.trim().isEmpty) return false;
    return File(photoPath).existsSync();
  }
}
