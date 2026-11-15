import 'package:equatable/equatable.dart';

import '../../../domain/entities/sync_queue_item_entity.dart';
import '../../../domain/entities/sync_status_entity.dart';

class SyncState extends Equatable {
  final bool isConfigured;
  final bool isLoading;
  final bool isSyncing;
  final SyncStatusEntity? status;
  final List<SyncQueueItemEntity> failedItems;
  final List<SyncQueueItemEntity> pendingItems;
  final String? error;

  const SyncState({
    required this.isConfigured,
    this.isLoading = false,
    this.isSyncing = false,
    this.status,
    this.failedItems = const [],
    this.pendingItems = const [],
    this.error,
  });

  SyncState copyWith({
    bool? isConfigured,
    bool? isLoading,
    bool? isSyncing,
    SyncStatusEntity? status,
    List<SyncQueueItemEntity>? failedItems,
    List<SyncQueueItemEntity>? pendingItems,
    String? error,
    bool clearError = false,
  }) {
    return SyncState(
      isConfigured: isConfigured ?? this.isConfigured,
      isLoading: isLoading ?? this.isLoading,
      isSyncing: isSyncing ?? this.isSyncing,
      status: status ?? this.status,
      failedItems: failedItems ?? this.failedItems,
      pendingItems: pendingItems ?? this.pendingItems,
      error: clearError ? null : error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [isConfigured, isLoading, isSyncing, status, failedItems, pendingItems, error];
}
