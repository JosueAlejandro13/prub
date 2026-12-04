import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/field_finding.dart';

/// Utilidades compartidas de formato y etiquetas de estado para hallazgos en campo
class FindingFormatters {
  /// Formatea fecha y hora en formato dd/MM/yyyy HH:mm
  static String formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year.toString();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }

  /// Etiqueta legible para el estado de ubicación
  static String locationLabel(FindingLocationStatus status) {
    switch (status) {
      case FindingLocationStatus.captured:
        return 'GPS capturado';
      case FindingLocationStatus.denied:
        return 'Sin GPS (permiso denegado)';
      case FindingLocationStatus.permanentlyDenied:
        return 'Sin GPS (permiso bloqueado)';
      case FindingLocationStatus.serviceDisabled:
        return 'Sin GPS (ubicación apagada)';
      case FindingLocationStatus.unavailable:
        return 'Sin GPS (señal no disponible)';
    }
  }

  /// Color asociado al estado de ubicación
  static Color locationColor(FindingLocationStatus status, BuildContext context) {
    switch (status) {
      case FindingLocationStatus.captured:
        return Theme.of(context).brightness == Brightness.dark
            ? AppTheme.portalGreen
            : AppTheme.primaryGreen;
      case FindingLocationStatus.serviceDisabled:
      case FindingLocationStatus.unavailable:
        return Colors.orangeAccent;
      case FindingLocationStatus.denied:
      case FindingLocationStatus.permanentlyDenied:
        return Colors.redAccent;
    }
  }

  /// Ícono asociado al estado de ubicación
  static IconData locationIcon(FindingLocationStatus status) {
    switch (status) {
      case FindingLocationStatus.captured:
        return Icons.location_on_rounded;
      case FindingLocationStatus.serviceDisabled:
        return Icons.location_off_rounded;
      case FindingLocationStatus.denied:
      case FindingLocationStatus.permanentlyDenied:
        return Icons.gpp_bad_rounded;
      case FindingLocationStatus.unavailable:
        return Icons.gps_off_rounded;
    }
  }

  /// Etiqueta legible para el estado de evidencia fotográfica
  static String photoLabel(FindingPhotoStatus status) {
    switch (status) {
      case FindingPhotoStatus.captured:
        return 'Evidencia fotográfica adjunta';
      case FindingPhotoStatus.cancelled:
        return 'Sin foto (selección cancelada)';
      case FindingPhotoStatus.denied:
        return 'Sin foto (permiso denegado)';
      case FindingPhotoStatus.none:
        return 'Sin fotografía adjunta';
    }
  }
}
