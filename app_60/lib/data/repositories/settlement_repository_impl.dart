import 'package:uuid/uuid.dart';

import '../../core/common/result.dart';
import '../../core/config/app_config.dart';
import '../../core/errors/app_error_codes.dart';
import '../../domain/entities/settlement_entity.dart';
import '../datasources/interfaces/auth_datasource.dart';
import '../datasources/interfaces/settlement_datasource.dart';
import '../models/settlement_batch_model.dart';

/// Local-first: open list reads the device sales cache. Server merge is only
/// via [refreshOpenFromServer] (manual). Settlements post locally then queue.
class SettlementRepositoryImpl {
  static const _uuid = Uuid();

  final SettlementLocalDatasource _local;
  final SettlementRemoteDatasource _remote;
  final AuthLocalDatasource _authLocal;

  SettlementRepositoryImpl({
    required SettlementLocalDatasource local,
    required SettlementRemoteDatasource remote,
    required AuthLocalDatasource authLocal,
  })  : _local = local,
        _remote = remote,
        _authLocal = authLocal;

  /// Open obligations from this device's sales cache only.
  Future<Result<List<OpenSettlementItemEntity>>> listOpen({
    String? fromDate,
    String? toDate,
    String? supplierName,
  }) async {
    try {
      final session = await _authLocal.getSession();
      if (session == null) {
        return Result.failureCode(AppErrors.sessionExpired);
      }
      final localItems = await _local.listOpen(
        userId: session.user.id,
        fromDate: fromDate,
        toDate: toDate,
        supplierName: supplierName,
      );
      return Result.success(localItems);
    } catch (error) {
      return Result.failure(error.toString());
    }
  }

  /// Manual refresh: merge company-wide open obligations from server into local.
  /// Admin / 会计 only; other roles stay on local list.
  Future<Result<List<OpenSettlementItemEntity>>> refreshOpenFromServer({
    String? fromDate,
    String? toDate,
    String? supplierName,
  }) async {
    try {
      final session = await _authLocal.getSession();
      if (session == null) {
        return Result.failureCode(AppErrors.sessionExpired);
      }
      final localItems = await _local.listOpen(
        userId: session.user.id,
        fromDate: fromDate,
        toDate: toDate,
        supplierName: supplierName,
      );
      if (!session.user.isAdminOrAccountant || !AppConfig.isApiConfigured) {
        return Result.success(localItems);
      }
      final remoteItems = await _remote.listOpen(
        token: session.token,
        fromDate: fromDate,
        toDate: toDate,
        supplierName: supplierName,
        companyScope: true,
      );
      final byKey = <String, OpenSettlementItemEntity>{};
      for (final item in localItems) {
        byKey[item.id.isNotEmpty ? item.id : '${item.saleItemId}_${item.userId}'] =
            item;
      }
      for (final item in remoteItems) {
        final key =
            item.id.isNotEmpty ? item.id : '${item.saleItemId}_${item.userId}';
        byKey.putIfAbsent(key, () => item);
      }
      final merged = byKey.values.toList(growable: false)
        ..sort((a, b) => a.soldAt.compareTo(b.soldAt));
      return Result.success(merged);
    } catch (error) {
      return Result.failure(error.toString());
    }
  }

  Future<Result<SettlementBatchModel>> settle({
    required String settleDate,
    required String paymentMethod,
    required String? supplierName,
    required String? note,
    required List<SettlementLineDraft> lines,
  }) async {
    try {
      final session = await _authLocal.getSession();
      if (session == null) {
        return Result.failureCode(AppErrors.sessionExpired);
      }
      if (lines.isEmpty) {
        return Result.failure('Select at least one item');
      }

      final total = lines.fold<double>(0, (sum, line) => sum + line.settleAmount);
      if (total <= 0) {
        return Result.failure('Settlement total must be greater than 0');
      }

      final batch = SettlementBatchModel(
        id: _uuid.v4(),
        userId: session.user.id,
        deviceId: session.device.id,
        supplierName: supplierName ?? '',
        settleDate: settleDate,
        paymentMethod: paymentMethod,
        totalAmount: total,
        expenseId: _uuid.v4(),
        note: note,
        createdAt: DateTime.now().toUtc(),
        lines: lines,
      );
      await _local.createBatch(batch);
      return Result.success(batch);
    } catch (error) {
      return Result.failure(error.toString());
    }
  }

  /// Uploads queued settlements. Called by the sync pipeline after sales, so
  /// the server already has the sales the obligations are matched against.
  Future<Result<void>> syncPendingSettlements() async {
    if (!AppConfig.isApiConfigured) {
      return Result.success(null);
    }

    try {
      final session = await _authLocal.getSession();
      if (session == null) {
        return Result.failureCode(AppErrors.sessionExpired);
      }

      final batches = await _local.getPendingBatches(userId: session.user.id);
      String? firstError;
      for (final batch in batches) {
        try {
          final data = await _remote.uploadSettlement(
            token: session.token,
            batch: batch,
          );
          final uploadedAt = DateTime.tryParse(data['uploadedAt']?.toString() ?? '') ?? DateTime.now();
          await _local.markSynced(batchId: batch.id, uploadedAt: uploadedAt.toUtc());
        } catch (error) {
          firstError ??= error.toString();
          await _local.markFailed(batchId: batch.id, error: error.toString());
        }
      }

      if (firstError != null) {
        return Result.failure(firstError);
      }
      return Result.success(null);
    } catch (error) {
      return Result.failure(error.toString());
    }
  }
}
