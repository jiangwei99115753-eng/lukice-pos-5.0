import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/datasources/local/technician_local_datasource.dart';
import '../../../domain/entities/technician_entity.dart';
import 'technician_state.dart';

final technicianLocalDatasourceProvider = Provider<TechnicianLocalDatasource>((ref) {
  return TechnicianLocalDatasourceImpl();
});

final technicianNotifierProvider =
    StateNotifierProvider<TechnicianNotifier, TechnicianState>((ref) {
  final datasource = ref.watch(technicianLocalDatasourceProvider);
  return TechnicianNotifier(datasource)..load();
});

class TechnicianNotifier extends StateNotifier<TechnicianState> {
  final TechnicianLocalDatasource _datasource;

  TechnicianNotifier(this._datasource) : super(const TechnicianState());

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final techs = await _datasource.getTechnicians();
      final settings = await _datasource.getStoreSettings();
      state = state.copyWith(
        isLoading: false,
        technicians: techs,
        storeSettings: settings,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> saveTechnician({
    String? id,
    required String techNo,
    required String name,
    String? phone,
    CommissionMode commissionMode = CommissionMode.inherit,
    double? rateValue,
    bool isActive = true,
  }) async {
    try {
      final entity = TechnicianEntity(
        id: id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        techNo: techNo.trim(),
        name: name.trim(),
        phone: phone?.trim().isEmpty == true ? null : phone?.trim(),
        commissionMode: commissionMode,
        rateValue: rateValue,
        isActive: isActive,
        createdAt: DateTime.now(),
      );
      await _datasource.saveTechnician(entity);
      await load();
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<void> toggleActive(String id, bool isActive) async {
    try {
      await _datasource.toggleTechnicianActive(id, isActive);
      await load();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteTechnician(String id) async {
    try {
      await _datasource.deleteTechnician(id);
      await load();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> updateStoreSettings(TechnicianStoreSettings settings) async {
    try {
      await _datasource.saveStoreSettings(settings);
      state = state.copyWith(storeSettings: settings);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}
