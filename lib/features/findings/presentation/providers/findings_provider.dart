import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/field_finding.dart';
import '../../domain/repositories/finding_repository.dart';
import 'findings_di_providers.dart';

/// Notifier para gestionar los hallazgos en campo aislados por el investigador activo
class FindingsNotifier extends Notifier<List<FieldFinding>> {
  FindingRepository get _repository => ref.read(findingRepositoryProvider);

  String get _userPhone {
    final authState = ref.read(authNotifierProvider);
    return authState.researcher?.phone ?? '';
  }

  @override
  List<FieldFinding> build() {
    final authState = ref.watch(authNotifierProvider);
    final phone = authState.researcher?.phone ?? '';
    if (phone.isNotEmpty) {
      Future.microtask(() => loadFindings());
    }
    return [];
  }

  /// Carga los hallazgos del investigador activo desde SQLite
  Future<void> loadFindings() async {
    final phone = _userPhone;
    if (phone.isEmpty) {
      state = [];
      return;
    }
    final items = await _repository.getFindingsForUser(phone);
    state = items;
  }

  /// Registra un nuevo hallazgo en campo y actualiza el estado en memoria
  Future<FieldFinding?> saveFinding(FieldFinding finding) async {
    final phone = _userPhone;
    if (phone.isEmpty) return null;

    final scopedFinding = finding.copyWith(userPhone: phone);
    final saved = await _repository.saveFinding(scopedFinding);
    state = [
      saved,
      ...state.where((item) => item.id != saved.id),
    ];
    return saved;
  }

  /// Elimina un hallazgo perteneciente al investigador activo
  Future<void> deleteFinding(String id) async {
    final phone = _userPhone;
    if (phone.isEmpty) return;

    await _repository.deleteFinding(id, phone);
    state = state.where((item) => item.id != id).toList();
  }
}

/// Provider global de hallazgos en campo reactivo a la sesión del investigador
final findingsProvider =
    NotifierProvider<FindingsNotifier, List<FieldFinding>>(FindingsNotifier.new);
