import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../characters/domain/entities/character.dart';

/// Hoja modal con tarjetas con imagen, buscador superior derecho y límite de 10 resultados visibles
class CharacterPickerSheet extends StatefulWidget {
  final List<Character> characters;

  const CharacterPickerSheet({super.key, required this.characters});

  @override
  State<CharacterPickerSheet> createState() => _CharacterPickerSheetState();
}

class _CharacterPickerSheetState extends State<CharacterPickerSheet> {
  static const int _maxVisibleItems = 10;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Character> get _filteredCharacters {
    final trimmed = _query.trim().toLowerCase();
    if (trimmed.isEmpty) return widget.characters;
    return widget.characters.where((c) {
      return c.name.toLowerCase().contains(trimmed) ||
          c.species.toLowerCase().contains(trimmed) ||
          c.status.toLowerCase().contains(trimmed);
    }).toList();
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'alive':
        return AppTheme.primaryGreen;
      case 'dead':
        return Colors.redAccent;
      default:
        return Colors.grey.shade600;
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredCharacters;
    final visible = filtered.take(_maxVisibleItems).toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (_, scrollController) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.borderColor(context),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Selecciona un personaje',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textColor(context),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'Cerrar',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 14, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    filtered.length > _maxVisibleItems
                        ? 'Mostrando $_maxVisibleItems de ${filtered.length}'
                        : '${filtered.length} disponible${filtered.length == 1 ? '' : 's'}',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.subtextColor(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 210,
                  height: 38,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    textInputAction: TextInputAction.search,
                    style: TextStyle(fontSize: 13, color: AppTheme.textColor(context)),
                    decoration: InputDecoration(
                      hintText: 'Buscar personaje...',
                      hintStyle: TextStyle(fontSize: 13, color: AppTheme.subtextColor(context)),
                      prefixIcon: const Icon(Icons.search_rounded, size: 18),
                      prefixIconConstraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.clear_rounded, size: 16),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                      filled: true,
                      fillColor: AppTheme.surfaceColor(context),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide(
                          color: isDark ? AppTheme.portalGreen : AppTheme.primaryGreen,
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: AppTheme.borderColor(context)),
          Expanded(
            child: visible.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.search_off_rounded, size: 48, color: AppTheme.textMuted),
                          const SizedBox(height: 10),
                          Text(
                            'No hay personajes que coincidan con "$_query".',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppTheme.subtextColor(context), fontSize: 14),
                          ),
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            child: const Text('Limpiar búsqueda'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
                    itemCount: visible.length,
                    itemBuilder: (ctx, index) {
                      final char = visible[index];
                      final statusColor = _statusColor(char.status);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => Navigator.of(context).pop(char),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 88,
                                height: 88,
                                child: char.image.trim().isNotEmpty
                                    ? CachedNetworkImage(
                                        imageUrl: char.image,
                                        fit: BoxFit.cover,
                                        placeholder: (_, _) => Container(
                                          color: AppTheme.surfaceColor(ctx),
                                          child: const Center(
                                            child: SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: AppTheme.primaryGreen,
                                              ),
                                            ),
                                          ),
                                        ),
                                        errorWidget: (_, _, _) => _imageFallback(ctx),
                                      )
                                    : _imageFallback(ctx),
                              ),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        char.name,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.textColor(ctx),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              color: statusColor,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              '${char.status} • ${char.species}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: AppTheme.subtextColor(ctx),
                                                fontWeight: FontWeight.w500,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Origen: ${char.originName}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AppTheme.subtextColor(ctx),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(right: 12),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.add_location_alt_rounded,
                                    size: 18,
                                    color: isDark ? AppTheme.portalGreen : AppTheme.primaryGreen,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _imageFallback(BuildContext context) {
    return Container(
      color: AppTheme.surfaceColor(context),
      child: const Icon(Icons.person_outline_rounded, size: 32, color: AppTheme.textMuted),
    );
  }
}
