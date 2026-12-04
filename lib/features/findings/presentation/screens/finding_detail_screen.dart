import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../domain/entities/field_finding.dart';
import '../providers/findings_provider.dart';
import '../widgets/finding_formatters.dart';
import '../widgets/finding_location_preview.dart';

/// Pantalla de detalle completo de un hallazgo en campo almacenado localmente
class FindingDetailScreen extends ConsumerWidget {
  final FieldFinding finding;

  const FindingDetailScreen({super.key, required this.finding});

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar hallazgo'),
        content: const Text(
          'Se eliminará este registro de hallazgo y su fotografía local. Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(findingsProvider.notifier).deleteFinding(finding.id);
      if (context.mounted) {
        AppSnackBar.showInfo(context, 'Hallazgo eliminado del registro local.');
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locColor = FindingFormatters.locationColor(finding.locationStatus, context);
    final hasLocalPhoto = finding.hasPhoto && File(finding.photoPath!).existsSync();

    return Scaffold(
      appBar: AppBar(
        title: Text(finding.characterName),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
            tooltip: 'Eliminar hallazgo',
            onPressed: () => _confirmDelete(context, ref),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        width: 52,
                        height: 52,
                        child: CachedNetworkImage(
                          imageUrl: finding.characterImage,
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) => Container(
                            color: AppTheme.surfaceColor(context),
                            child: const Icon(Icons.person, color: AppTheme.textMuted),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            finding.characterName,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: AppTheme.textColor(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${finding.characterSpecies} • ${finding.characterStatus}',
                            style: TextStyle(color: AppTheme.subtextColor(context), fontSize: 13),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Registrado: ${FindingFormatters.formatDateTime(finding.createdAt)}',
                            style: TextStyle(color: AppTheme.subtextColor(context), fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(FindingFormatters.locationIcon(finding.locationStatus), color: locColor, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          FindingFormatters.locationLabel(finding.locationStatus),
                          style: TextStyle(fontWeight: FontWeight.bold, color: locColor, fontSize: 14),
                        ),
                      ],
                    ),
                    Divider(color: AppTheme.borderColor(context), height: 20),
                    if (finding.hasCoordinates)
                      FindingLocationPreview(
                        latitude: finding.latitude!,
                        longitude: finding.longitude!,
                        accuracy: finding.accuracy,
                        statusColor: locColor,
                      )
                    else
                      Text(
                        'Este hallazgo se guardó bajo contingencia sin coordenadas GPS.',
                        style: TextStyle(color: AppTheme.subtextColor(context), fontSize: 13),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.photo_camera_rounded,
                          size: 20,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppTheme.portalGreen
                              : AppTheme.primaryGreen,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Evidencia',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppTheme.textColor(context),
                          ),
                        ),
                      ],
                    ),
                    Divider(color: AppTheme.borderColor(context), height: 18),
                    if (hasLocalPhoto)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          height: 240,
                          child: Image.file(
                            File(finding.photoPath!),
                            fit: BoxFit.cover,
                          ),
                        ),
                      )
                    else
                      Container(
                        height: 140,
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceColor(context),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.borderColor(context)),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.image_not_supported_outlined, size: 42, color: AppTheme.textMuted),
                            const SizedBox(height: 8),
                            Text(
                              FindingFormatters.photoLabel(finding.photoStatus),
                              style: TextStyle(color: AppTheme.subtextColor(context), fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Observaciones de Campo',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppTheme.textColor(context),
                      ),
                    ),
                    Divider(color: AppTheme.borderColor(context), height: 18),
                    Text(
                      (finding.notes == null || finding.notes!.trim().isEmpty)
                          ? 'Sin observaciones adicionales.'
                          : finding.notes!,
                      style: TextStyle(
                        color: AppTheme.subtextColor(context),
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
