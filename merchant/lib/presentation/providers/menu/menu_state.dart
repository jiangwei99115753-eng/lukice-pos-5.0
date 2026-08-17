import 'package:equatable/equatable.dart';

import '../../../domain/entities/menu_snapshot_entity.dart';

class MenuState extends Equatable {
  final bool isLoading;
  final bool isSyncing;
  final bool isSavingPreferences;
  final bool isSavingPrice;
  final MenuSnapshotEntity? menu;
  final String? error;

  const MenuState({
    this.isLoading = false,
    this.isSyncing = false,
    this.isSavingPreferences = false,
    this.isSavingPrice = false,
    this.menu,
    this.error,
  });

  MenuState copyWith({
    bool? isLoading,
    bool? isSyncing,
    bool? isSavingPreferences,
    bool? isSavingPrice,
    MenuSnapshotEntity? menu,
    String? error,
    bool clearError = false,
  }) {
    return MenuState(
      isLoading: isLoading ?? this.isLoading,
      isSyncing: isSyncing ?? this.isSyncing,
      isSavingPreferences: isSavingPreferences ?? this.isSavingPreferences,
      isSavingPrice: isSavingPrice ?? this.isSavingPrice,
      menu: menu ?? this.menu,
      error: clearError ? null : error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [isLoading, isSyncing, isSavingPreferences, isSavingPrice, menu, error];
}
