import 'package:equatable/equatable.dart';
import '../../../domain/entities/technician_entity.dart';

class TechnicianState extends Equatable {
  final bool isLoading;
  final String? error;
  final List<TechnicianEntity> technicians;
  final TechnicianStoreSettings storeSettings;

  const TechnicianState({
    this.isLoading = false,
    this.error,
    this.technicians = const [],
    this.storeSettings = const TechnicianStoreSettings(),
  });

  List<TechnicianEntity> get activeTechnicians =>
      technicians.where((t) => t.isActive).toList(growable: false);

  TechnicianState copyWith({
    bool? isLoading,
    String? error,
    bool clearError = false,
    List<TechnicianEntity>? technicians,
    TechnicianStoreSettings? storeSettings,
  }) {
    return TechnicianState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      technicians: technicians ?? this.technicians,
      storeSettings: storeSettings ?? this.storeSettings,
    );
  }

  @override
  List<Object?> get props => [isLoading, error, technicians, storeSettings];
}
