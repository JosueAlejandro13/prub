import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../characters/presentation/providers/character_di_providers.dart';

enum _LocationViewMode { coords, map }

/// Widget reutilizable que alterna entre coordenadas textuales y mapa OpenStreetMap nativo en Flutter
class FindingLocationPreview extends ConsumerStatefulWidget {
  final double latitude;
  final double longitude;
  final double? accuracy;
  final bool isFromCache;
  final Color statusColor;

  const FindingLocationPreview({
    super.key,
    required this.latitude,
    required this.longitude,
    this.accuracy,
    this.isFromCache = false,
    required this.statusColor,
  });

  @override
  ConsumerState<FindingLocationPreview> createState() => _FindingLocationPreviewState();
}

class _FindingLocationPreviewState extends ConsumerState<FindingLocationPreview> {
  _LocationViewMode _viewMode = _LocationViewMode.coords;
  final MapController _mapController = MapController();

  @override
  void didUpdateWidget(covariant FindingLocationPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_viewMode == _LocationViewMode.map &&
        (oldWidget.latitude != widget.latitude || oldWidget.longitude != widget.longitude)) {
      _mapController.move(LatLng(widget.latitude, widget.longitude), 16);
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isOffline = ref.watch(connectivityStreamProvider).value == false;
    final point = LatLng(widget.latitude, widget.longitude);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor(context),
              borderRadius: BorderRadius.circular(50),
              border: Border.all(color: AppTheme.borderColor(context), width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SegmentPillButton(
                  label: 'Coord',
                  icon: Icons.my_location_rounded,
                  isSelected: _viewMode == _LocationViewMode.coords,
                  onTap: () => setState(() => _viewMode = _LocationViewMode.coords),
                ),
                const SizedBox(width: 2),
                _SegmentPillButton(
                  label: 'Mapa',
                  icon: Icons.map_rounded,
                  isSelected: _viewMode == _LocationViewMode.map,
                  onTap: () => setState(() => _viewMode = _LocationViewMode.map),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (_viewMode == _LocationViewMode.coords)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: widget.statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: widget.statusColor.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.location_on_rounded, color: widget.statusColor, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      widget.isFromCache
                          ? 'Última ubicación conocida'
                          : 'Coordenadas capturadas',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: widget.statusColor,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Latitud: ${widget.latitude.toStringAsFixed(6)}',
                  style: TextStyle(color: AppTheme.textColor(context), fontSize: 13),
                ),
                Text(
                  'Longitud: ${widget.longitude.toStringAsFixed(6)}',
                  style: TextStyle(color: AppTheme.textColor(context), fontSize: 13),
                ),
                if (widget.accuracy != null)
                  Text(
                    'Precisión aprox.: ±${widget.accuracy!.toStringAsFixed(0)} m',
                    style: TextStyle(color: AppTheme.subtextColor(context), fontSize: 12),
                  ),
              ],
            ),
          )
        else
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 220,
              decoration: BoxDecoration(
                border: Border.all(color: AppTheme.borderColor(context)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: point,
                      initialZoom: 16,
                      backgroundColor: AppTheme.surfaceColor(context),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.maddsystems.explorers.multiverse_explorers',
                        errorTileCallback: (_, _, _) {},
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: point,
                            width: 44,
                            height: 44,
                            alignment: Alignment.topCenter,
                            child: const Icon(
                              Icons.location_on_rounded,
                              color: Colors.redAccent,
                              size: 40,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (isOffline)
                    Positioned(
                      top: 8,
                      left: 8,
                      right: 52,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Modo sin internet: ubicación guardada sin mosaicos en línea',
                          style: TextStyle(color: Colors.white, fontSize: 11),
                        ),
                      ),
                    ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Material(
                      color: AppTheme.cardBgColor(context).withValues(alpha: 0.92),
                      shape: const CircleBorder(),
                      elevation: 2,
                      child: IconButton(
                        icon: const Icon(Icons.my_location_rounded, size: 18),
                        tooltip: 'Centrar mapa',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _mapController.move(point, 16),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${widget.latitude.toStringAsFixed(5)}, ${widget.longitude.toStringAsFixed(5)} • © OpenStreetMap',
                        style: const TextStyle(color: Colors.white, fontSize: 10),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SegmentPillButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _SegmentPillButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeBg = AppTheme.primaryGreen;
    final inactiveFg = AppTheme.subtextColor(context);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(50),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: activeBg.withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? Colors.white : inactiveFg,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : inactiveFg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
