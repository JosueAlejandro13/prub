import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../characters/domain/entities/character.dart';
import '../../data/services/location_service.dart';
import '../../data/services/media_service.dart';
import '../../domain/entities/field_finding.dart';
import '../providers/findings_di_providers.dart';
import '../providers/findings_provider.dart';
import '../widgets/finding_formatters.dart';

/// Pantalla para documentar un hallazgo en campo con ubicación real y evidencia fotográfica
class CreateFindingScreen extends ConsumerStatefulWidget {
  final Character character;

  const CreateFindingScreen({super.key, required this.character});

  @override
  ConsumerState<CreateFindingScreen> createState() => _CreateFindingScreenState();
}

class _CreateFindingScreenState extends ConsumerState<CreateFindingScreen>
    with WidgetsBindingObserver {
  final TextEditingController _notesController = TextEditingController();

  bool _isCapturingLocation = false;
  bool _isPickingMedia = false;
  bool _isSaving = false;
  bool _awaitingSettingsReturn = false;

  LocationCaptureResult? _locationResult;
  String? _selectedPhotoPath;
  FindingPhotoStatus _photoStatus = FindingPhotoStatus.none;
  MediaCaptureResult? _lastMediaNotice;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_captureLocation);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _notesController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _awaitingSettingsReturn) {
      _awaitingSettingsReturn = false;
      _recheckPermissionsAfterSettings();
    }
  }

  Future<void> _recheckPermissionsAfterSettings() async {
    final locationService = ref.read(locationServiceProvider);
    final mediaService = ref.read(mediaServiceProvider);

    final accessState = await locationService.checkAccessState();
    if (!mounted) return;

    if (accessState == LocationAccessState.granted &&
        (_locationResult == null || !_locationResult!.hasCoordinates)) {
      await _captureLocation();
    } else if (accessState == LocationAccessState.serviceDisabled) {
      setState(() {
        _locationResult = const LocationCaptureResult(
          status: FindingLocationStatus.serviceDisabled,
          message: 'La ubicación sigue desactivada en el dispositivo.',
        );
      });
    } else if (accessState == LocationAccessState.permanentlyDenied) {
      setState(() {
        _locationResult = const LocationCaptureResult(
          status: FindingLocationStatus.permanentlyDenied,
          message: 'El permiso de ubicación sigue bloqueado en Ajustes.',
        );
      });
    }

    final cameraStatus = await mediaService.checkCameraPermissionStatus();
    if (!mounted) return;
    if (cameraStatus.isGranted &&
        (_lastMediaNotice?.outcome == MediaOutcome.permissionPermanentlyDenied ||
            _lastMediaNotice?.outcome == MediaOutcome.permissionDenied)) {
      setState(() {
        _lastMediaNotice = const MediaCaptureResult(
          outcome: MediaOutcome.cancelled,
          message: 'Permiso de cámara habilitado. Ya puedes tomar fotografía.',
        );
      });
      AppSnackBar.showSuccess(context, 'Permiso de cámara habilitado.');
    }
  }

  Future<void> _captureLocation() async {
    if (_isCapturingLocation) return;
    setState(() => _isCapturingLocation = true);

    final result = await ref.read(locationServiceProvider).captureCurrentLocation();
    if (!mounted) return;

    setState(() {
      _locationResult = result;
      _isCapturingLocation = false;
    });
  }

  Future<void> _handleCameraCapture() async {
    if (_isPickingMedia) return;
    setState(() => _isPickingMedia = true);

    final result = await ref.read(mediaServiceProvider).captureFromCamera();
    if (!mounted) return;

    _applyMediaResult(result);
  }

  Future<void> _handleGalleryPick() async {
    if (_isPickingMedia) return;
    setState(() => _isPickingMedia = true);

    final result = await ref.read(mediaServiceProvider).pickFromGallery();
    if (!mounted) return;

    _applyMediaResult(result);
  }

  void _applyMediaResult(MediaCaptureResult result) {
    setState(() {
      _isPickingMedia = false;
      _lastMediaNotice = result;

      if (result.isSuccess) {
        _selectedPhotoPath = result.filePath;
        _photoStatus = FindingPhotoStatus.captured;
      } else if (_selectedPhotoPath == null) {
        if (result.outcome == MediaOutcome.cancelled) {
          _photoStatus = FindingPhotoStatus.cancelled;
        } else if (result.outcome == MediaOutcome.permissionDenied ||
            result.outcome == MediaOutcome.permissionPermanentlyDenied) {
          _photoStatus = FindingPhotoStatus.denied;
        }
      }
    });

    if (result.isSuccess) {
      AppSnackBar.showSuccess(context, result.message);
    } else if (result.outcome == MediaOutcome.cancelled) {
      AppSnackBar.showInfo(context, result.message);
    } else {
      AppSnackBar.showError(context, result.message);
    }
  }

  Future<void> _openLocationSettings() async {
    _awaitingSettingsReturn = true;
    await ref.read(locationServiceProvider).openLocationSettings();
  }

  Future<void> _openAppSettings() async {
    _awaitingSettingsReturn = true;
    await ref.read(mediaServiceProvider).openAppSettingsPage();
  }

  Future<void> _saveFinding() async {
    if (_isSaving) return;

    final userPhone = ref.read(authNotifierProvider).researcher?.phone ?? '';
    if (userPhone.isEmpty) {
      AppSnackBar.showError(context, 'Sesión no válida. Inicia sesión nuevamente.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final findingId = '${DateTime.now().microsecondsSinceEpoch}_${widget.character.id}';
      final loc = _locationResult;
      final locationStatus = loc?.status ?? FindingLocationStatus.unavailable;
      final trimmedNotes = _notesController.text.trim();

      final finding = FieldFinding(
        id: findingId,
        userPhone: userPhone,
        characterId: widget.character.id,
        characterName: widget.character.name,
        characterStatus: widget.character.status,
        characterSpecies: widget.character.species,
        characterImage: widget.character.image,
        notes: trimmedNotes.isEmpty ? null : trimmedNotes,
        latitude: loc?.latitude,
        longitude: loc?.longitude,
        accuracy: loc?.accuracy,
        locationStatus: locationStatus,
        photoPath: _selectedPhotoPath,
        photoStatus: _selectedPhotoPath != null
            ? FindingPhotoStatus.captured
            : _photoStatus,
        createdAt: DateTime.now(),
      );

      await ref.read(findingsProvider.notifier).saveFinding(finding);
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Hallazgo en campo registrado localmente.');
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'No se pudo guardar el hallazgo. Intenta de nuevo.');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = isDark ? AppTheme.portalGreen : AppTheme.primaryGreen;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Registrar Hallazgo'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildCharacterHeader(context),
            const SizedBox(height: 14),
            _buildLocationCard(context, accentColor),
            const SizedBox(height: 14),
            _buildPhotoCard(context, accentColor),
            const SizedBox(height: 14),
            _buildNotesCard(context),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: (_isSaving || _isCapturingLocation || _isPickingMedia)
                  ? null
                  : _saveFinding,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.save_alt_rounded, color: Colors.white),
              label: Text(
                _isSaving ? 'GUARDANDO HALLAZGO...' : 'GUARDAR HALLAZGO EN CAMPO',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
                disabledBackgroundColor: AppTheme.primaryGreen.withValues(alpha: 0.5),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCharacterHeader(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 56,
                height: 56,
                child: CachedNetworkImage(
                  imageUrl: widget.character.image,
                  fit: BoxFit.cover,
                  errorWidget: (_, _, _) => Container(
                    color: AppTheme.surfaceColor(context),
                    child: const Icon(Icons.person_outline, color: AppTheme.textMuted),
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
                    widget.character.name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textColor(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${widget.character.species} • ${widget.character.status}',
                    style: TextStyle(fontSize: 13, color: AppTheme.subtextColor(context)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationCard(BuildContext context, Color accentColor) {
    final loc = _locationResult;
    final status = loc?.status ?? FindingLocationStatus.unavailable;
    final statusColor = FindingFormatters.locationColor(status, context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.my_location_rounded, color: accentColor, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Ubicación del Hallazgo',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textColor(context),
                  ),
                ),
                const Spacer(),
                if (!_isCapturingLocation)
                  TextButton.icon(
                    onPressed: _captureLocation,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Actualizar'),
                  ),
              ],
            ),
            Divider(color: AppTheme.borderColor(context), height: 18),
            if (_isCapturingLocation)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryGreen),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text('Obteniendo ubicación real del dispositivo...'),
                    ),
                  ],
                ),
              )
            else if (loc != null && loc.hasCoordinates)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(FindingFormatters.locationIcon(status), color: statusColor, size: 18),
                            const SizedBox(width: 6),
                            Text(
                              loc.isFromCache
                                  ? 'Última ubicación conocida'
                                  : 'Coordenadas capturadas',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: statusColor,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Latitud: ${loc.latitude!.toStringAsFixed(6)}',
                          style: TextStyle(color: AppTheme.textColor(context), fontSize: 13),
                        ),
                        Text(
                          'Longitud: ${loc.longitude!.toStringAsFixed(6)}',
                          style: TextStyle(color: AppTheme.textColor(context), fontSize: 13),
                        ),
                        if (loc.accuracy != null)
                          Text(
                            'Precisión aprox.: ±${loc.accuracy!.toStringAsFixed(0)} m',
                            style: TextStyle(color: AppTheme.subtextColor(context), fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                ],
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(FindingFormatters.locationIcon(status), color: statusColor, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                FindingFormatters.locationLabel(status),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: statusColor,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          loc?.message ??
                              'No se pudo obtener la ubicación. Puedes reintentar o guardar el hallazgo registrando esta contingencia.',
                          style: TextStyle(color: AppTheme.subtextColor(context), fontSize: 12, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (status == FindingLocationStatus.serviceDisabled)
                        OutlinedButton.icon(
                          onPressed: _openLocationSettings,
                          icon: const Icon(Icons.settings_rounded, size: 18),
                          label: const Text('Activar ubicación'),
                        ),
                      if (status == FindingLocationStatus.permanentlyDenied)
                        OutlinedButton.icon(
                          onPressed: _openAppSettings,
                          icon: const Icon(Icons.settings_applications_rounded, size: 18),
                          label: const Text('Abrir Ajustes'),
                        ),
                      OutlinedButton.icon(
                        onPressed: _captureLocation,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Reintentar GPS'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Nota: Si continúas sin GPS, el hallazgo se guardará de forma segura indicando el motivo.',
                    style: TextStyle(fontSize: 11, color: AppTheme.subtextColor(context)),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoCard(BuildContext context, Color accentColor) {
    final mediaNotice = _lastMediaNotice;
    final showCameraSettingsButton =
        mediaNotice?.outcome == MediaOutcome.permissionPermanentlyDenied;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.photo_camera_rounded, color: accentColor, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Evidencia Fotográfica',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textColor(context),
                  ),
                ),
              ],
            ),
            Divider(color: AppTheme.borderColor(context), height: 18),
            if (_selectedPhotoPath != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 200,
                  child: Image.file(
                    File(_selectedPhotoPath!),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: AppTheme.surfaceColor(context),
                      child: const Center(
                        child: Icon(Icons.broken_image_outlined, size: 48, color: AppTheme.textMuted),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _isPickingMedia
                      ? null
                      : () {
                          setState(() {
                            _selectedPhotoPath = null;
                            _photoStatus = FindingPhotoStatus.none;
                          });
                        },
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                  label: const Text('Quitar foto', style: TextStyle(color: Colors.redAccent)),
                ),
              ),
            ] else
              Container(
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.add_a_photo_outlined, size: 36, color: AppTheme.textMuted),
                    const SizedBox(height: 8),
                    Text(
                      FindingFormatters.photoLabel(_photoStatus),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppTheme.subtextColor(context)),
                    ),
                  ],
                ),
              ),
            if (mediaNotice != null && !mediaNotice.isSuccess) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (mediaNotice.outcome == MediaOutcome.cancelled
                          ? Colors.orangeAccent
                          : Colors.redAccent)
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mediaNotice.message,
                      style: TextStyle(fontSize: 12, color: AppTheme.textColor(context)),
                    ),
                    if (showCameraSettingsButton) ...[
                      const SizedBox(height: 6),
                      OutlinedButton.icon(
                        onPressed: _openAppSettings,
                        icon: const Icon(Icons.settings_rounded, size: 16),
                        label: const Text('Abrir Ajustes de la app'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isPickingMedia ? null : _handleCameraCapture,
                    icon: const Icon(Icons.camera_alt_rounded, size: 18),
                    label: const Text('Tomar foto'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isPickingMedia ? null : _handleGalleryPick,
                    icon: const Icon(Icons.photo_library_rounded, size: 18),
                    label: const Text('Galería'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotesCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Observaciones de Campo',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppTheme.textColor(context),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _notesController,
              maxLines: 3,
              style: TextStyle(color: AppTheme.textColor(context), fontSize: 14),
              decoration: const InputDecoration(
                hintText: 'Describe dónde y en qué condiciones encontraste al personaje...',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
