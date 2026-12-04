import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../characters/domain/entities/character.dart';
import '../../../characters/presentation/providers/character_di_providers.dart';
import '../../../characters/presentation/providers/character_list_provider.dart';
import '../../../characters/presentation/providers/saved_characters_provider.dart';
import '../../domain/entities/field_finding.dart';
import '../providers/findings_provider.dart';
import '../widgets/finding_formatters.dart';
import 'create_finding_screen.dart';
import 'finding_detail_screen.dart';

/// Pantalla de historial de hallazgos en campo aislados por investigador
class FindingsScreen extends ConsumerWidget {
  const FindingsScreen({super.key});

  Future<void> _openCharacterPickerForFinding(BuildContext context, WidgetRef ref) async {
    final saved = ref.read(savedCharactersProvider);
    final loaded = ref.read(characterListProvider).characters;
    final cached = await ref.read(characterLocalDataSourceProvider).getCachedCharacters();

    final Map<int, Character> availableMap = {};
    for (final c in [...saved, ...loaded, ...cached]) {
      availableMap.putIfAbsent(c.id, () => c);
    }
    final available = availableMap.values.toList();

    if (!context.mounted) return;
    if (available.isEmpty) {
      AppSnackBar.showInfo(
        context,
        'Explora o guarda un personaje primero para vincular un hallazgo.',
      );
      return;
    }

    final selected = await showModalBottomSheet<Character>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, controller) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Selecciona un personaje',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textColor(ctx),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.separated(
                controller: controller,
                itemCount: available.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, index) {
                  final char = available[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.surfaceColor(ctx),
                      child: const Icon(Icons.person_search_rounded, color: AppTheme.primaryGreen),
                    ),
                    title: Text(
                      char.name,
                      style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textColor(ctx)),
                    ),
                    subtitle: Text('${char.species} • ${char.status}'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(ctx).pop(char),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    if (selected != null && context.mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CreateFindingScreen(character: selected),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final findings = ref.watch(findingsProvider);
    final authState = ref.watch(authNotifierProvider);
    final userPhone = authState.researcher?.phone ?? 'Desconocido';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hallazgos en Campo'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_location_alt_rounded),
            tooltip: 'Nuevo hallazgo',
            onPressed: () => _openCharacterPickerForFinding(context, ref),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(28),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8, left: 16, right: 16),
            child: Row(
              children: [
                Icon(
                  Icons.person_pin,
                  size: 16,
                  color: isDark ? AppTheme.portalGreen : AppTheme.primaryDark,
                ),
                const SizedBox(width: 6),
                Text(
                  'Espacio de trabajo celular: $userPhone',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppTheme.portalGreen : AppTheme.primaryDark,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: findings.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceColor(context),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.explore_off_outlined, size: 56, color: AppTheme.textMuted),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Aún no registras hallazgos en campo',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textColor(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Abre cualquier personaje o toca el botón inferior para documentar ubicación real y fotografía sin depender de internet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppTheme.subtextColor(context), height: 1.4),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () => _openCharacterPickerForFinding(context, ref),
                      icon: const Icon(Icons.add_location_alt_rounded, color: Colors.white),
                      label: const Text(
                        'Registrar primer hallazgo',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryGreen),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
              itemCount: findings.length,
              itemBuilder: (context, index) {
                final finding = findings[index];
                return _FindingListCard(
                  finding: finding,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => FindingDetailScreen(finding: finding),
                      ),
                    );
                  },
                );
              },
            ),
      floatingActionButton: findings.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: () => _openCharacterPickerForFinding(context, ref),
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_location_alt_rounded),
              label: const Text('Nuevo hallazgo'),
            )
          : null,
    );
  }
}

class _FindingListCard extends StatelessWidget {
  final FieldFinding finding;
  final VoidCallback onTap;

  const _FindingListCard({required this.finding, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final locColor = FindingFormatters.locationColor(finding.locationStatus, context);
    final hasFile = finding.hasPhoto && File(finding.photoPath!).existsSync();

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: hasFile
                      ? Image.file(
                          File(finding.photoPath!),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _photoFallback(context),
                        )
                      : _photoFallback(context),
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
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textColor(context),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      FindingFormatters.formatDateTime(finding.createdAt),
                      style: TextStyle(fontSize: 12, color: AppTheme.subtextColor(context)),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(FindingFormatters.locationIcon(finding.locationStatus), size: 14, color: locColor),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            finding.hasCoordinates
                                ? '${finding.latitude!.toStringAsFixed(4)}, ${finding.longitude!.toStringAsFixed(4)}'
                                : FindingFormatters.locationLabel(finding.locationStatus),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: locColor, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    if (finding.notes != null && finding.notes!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        finding.notes!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: AppTheme.subtextColor(context)),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _photoFallback(BuildContext context) {
    return Container(
      color: AppTheme.surfaceColor(context),
      child: const Icon(Icons.photo_camera_back_outlined, color: AppTheme.textMuted),
    );
  }
}
