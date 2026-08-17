import 'package:equatable/equatable.dart';

class SyncStatusEntity extends Equatable {
  final int pendingSales;
  final int pendingExpenses;
  final int failedItems;
  final DateTime? lastAttemptAt;
  final DateTime? lastCompletedAt;

  const SyncStatusEntity({
    required this.pendingSales,
    required this.pendingExpenses,
    required this.failedItems,
    this.lastAttemptAt,
    this.lastCompletedAt,
  });

  int get pendingItems => pendingSales + pendingExpenses;

  bool get hasFailures => failedItems > 0;

  @override
  List<Object?> get props => [
        pendingSales,
        pendingExpenses,
        failedItems,
        lastAttemptAt,
        lastCompletedAt,
      ];
}
