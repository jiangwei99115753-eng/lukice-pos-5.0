import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../core/common/result.dart';
import '../../core/config/app_config.dart';
import '../../core/config/sync_policy.dart';
import '../../core/errors/app_error_codes.dart';
import '../../core/services/report/company_full_report_cache.dart';
import '../../core/services/sales/sale_pricing_service.dart';
import '../../core/services/sync/daily_upload_budget.dart';
import '../../core/services/sync/sync_upload_policy.dart';
import '../../domain/entities/sale_entity.dart';
import '../../domain/entities/sale_item_entity.dart';
import '../../domain/repositories/sales_repository.dart';
import '../../domain/usecases/params/create_sale_params.dart';
import '../../domain/usecases/params/refund_sale_params.dart';
import '../datasources/interfaces/auth_datasource.dart';
import '../datasources/interfaces/sales_datasource.dart';
import '../models/auth_session_model.dart';
import '../models/sale_model.dart';

class SalesRepositoryImpl implements SalesRepository {
  static const _uuid = Uuid();

  final SalesLocalDatasource _localDatasource;
  final SalesRemoteDatasource _remoteDatasource;
  final AuthLocalDatasource _authLocalDatasource;
  final SharedPreferences _sharedPreferences;

  SalesRepositoryImpl({
    required SalesLocalDatasource localDatasource,
    required SalesRemoteDatasource remoteDatasource,
    required AuthLocalDatasource authLocalDatasource,
    required SharedPreferences sharedPreferences,
  })  : _localDatasource = localDatasource,
        _remoteDatasource = remoteDatasource,
        _authLocalDatasource = authLocalDatasource,
        _sharedPreferences = sharedPreferences;

  @override
  Future<Result<SaleEntity>> createSale(CreateSaleParams params) async {
    try {
      final session = await _requireSession();
      final validationError = _validate(params);
      if (validationError != null) {
        return Result.failure(validationError);
      }

      final subtotal = SalePricingService.money(params.items.fold(0, (total, item) => total + item.total));
      final discountValue = params.discountValue;
      final discountAmount = SalePricingService.discountAmount(
        subtotal: subtotal,
        type: params.discountType,
        value: discountValue,
      );
      final total = SalePricingService.total(
        subtotal: subtotal,
        type: params.discountType,
        value: discountValue,
      );
      final receivedAmount =
          params.paymentMethod == PaymentMethod.cash ? SalePricingService.money(params.receivedAmount) : total;
      if (receivedAmount < total) {
        return Result.failure('Amount received cannot be less than the total due.');
      }

      final now = DateTime.now();
      final sale = SaleModel(
        id: _uuid.v4(),
        eventType: LedgerEventType.sale,
        orderNo: '',
        deviceId: session.device.id,
        userId: session.user.id,
        vipNumber: _optionalText(params.vipNumber),
        items: params.items
            .map(
              (item) => SaleItemEntity(
                id: _uuid.v4(),
                productId: item.product.id,
                service: item.product.name,
                quantity: item.quantity,
                price: item.product.effectivePrice,
                total: SalePricingService.money(item.total),
                note: item.product.note,
                requiresSettlement: item.product.requiresSettlement,
                supplierName: item.product.supplierName,
                supplierCost: item.product.supplierCost,
                techNo: item.techNo,
                techName: item.techName,
                commissionAmount: item.commissionAmount,
                serviceType: item.serviceType,
              ),
            )
            .toList(growable: false),
        subtotal: subtotal,
        discountType: params.discountType,
        discountValue: discountValue,
        discountAmount: discountAmount,
        total: total,
        paymentMethod: params.paymentMethod,
        receivedAmount: receivedAmount,
        changeAmount: SalePricingService.money(receivedAmount - total),
        note: _optionalText(params.note),
        createdAt: now,
        syncStatus: SaleSyncStatus.pending,
      );
      final persistedSale = await _localDatasource.createSale(sale);
      // Queued only — auto-sync uploads in batches on a schedule.
      return Result.success(persistedSale);
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<int>> syncPendingSales() async {
    try {
      if (!AppConfig.isApiConfigured) {
        return Result.success(0);
      }

      final session = await _requireSession();
      final budget = DailyUploadBudget(_sharedPreferences);
      if (budget.isExhausted) {
        return Result.failureCode(AppErrors.dailyUploadLimit);
      }

      final pendingSales = await _localDatasource.getPendingSales(
        userId: session.user.id,
        limit: SyncPolicy.batchSize,
      );
      if (pendingSales.isEmpty) {
        return Result.success(0);
      }

      final syncedCount = await _uploadSalesChunk(
        session: session,
        budget: budget,
        sales: pendingSales,
      );
      return Result.success(syncedCount);
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  Future<int> _uploadSalesChunk({
    required AuthSessionModel session,
    required DailyUploadBudget budget,
    required List<SaleModel> sales,
  }) async {
    for (var attempt = 1; attempt <= 3; attempt++) {
      try {
        final results = await _remoteDatasource.uploadSalesBatch(
          token: session.token,
          sales: sales,
        );
        return _applySalesUploadResults(
          session: session,
          budget: budget,
          sales: sales,
          results: results,
        );
      } catch (error) {
        if (isTransientUploadError(error) && attempt < 3) {
          await Future<void>.delayed(transientRetryDelay(attempt));
          continue;
        }
        var syncedCount = 0;
        for (final sale in sales) {
          if (budget.isExhausted) {
            await _markSaleDailyLimit(sale.id);
            return syncedCount;
          }
          if (await _uploadOneSale(session: session, budget: budget, sale: sale)) {
            syncedCount += 1;
          }
        }
        return syncedCount;
      }
    }
    return 0;
  }

  Future<int> _applySalesUploadResults({
    required AuthSessionModel session,
    required DailyUploadBudget budget,
    required List<SaleModel> sales,
    required List<SaleUploadResult> results,
  }) async {
    final resultsById = {for (final row in results) row.id: row};
    var syncedCount = 0;
    for (final sale in sales) {
      if (budget.isExhausted) {
        await _markSaleDailyLimit(sale.id);
        break;
      }
      final result = resultsById[sale.id];
      if (result != null && result.ok) {
        await _localDatasource.markSynced(saleId: sale.id, uploadedAt: result.uploadedAt!);
        if (!result.duplicate) {
          await budget.recordSuccess();
        }
        syncedCount += 1;
        continue;
      }
      if (result?.error != null &&
          await _reconcileSaleOrMarkFailed(
            session: session,
            budget: budget,
            sale: sale,
            error: result!.error!,
          )) {
        syncedCount += 1;
        continue;
      }
      if (await _uploadOneSale(session: session, budget: budget, sale: sale)) {
        syncedCount += 1;
      }
    }
    return syncedCount;
  }

  Future<bool> _uploadOneSale({
    required AuthSessionModel session,
    required DailyUploadBudget budget,
    required SaleModel sale,
  }) async {
    Object? lastError;
    for (var attempt = 1; attempt <= 3; attempt++) {
      try {
        final uploadedAt = await _remoteDatasource.uploadSale(token: session.token, sale: sale);
        await _localDatasource.markSynced(saleId: sale.id, uploadedAt: uploadedAt);
        await budget.recordSuccess();
        return true;
      } catch (error) {
        lastError = error;
        if (isTransientUploadError(error) && attempt < 3) {
          await Future<void>.delayed(transientRetryDelay(attempt));
          continue;
        }
        break;
      }
    }
    return _reconcileSaleOrMarkFailed(
      session: session,
      budget: budget,
      sale: sale,
      error: lastError ?? 'Sync failed',
    );
  }

  Future<bool> _reconcileSaleOrMarkFailed({
    required AuthSessionModel session,
    required DailyUploadBudget budget,
    required SaleModel sale,
    required Object error,
  }) async {
    final code = AppErrors.normalize(error);
    if (!AppErrors.isSessionExpiredCode(code) && code != AppErrors.dailyUploadLimit.code) {
      try {
        final uploadedAt = await _remoteDatasource.uploadSale(token: session.token, sale: sale);
        await _localDatasource.markSynced(saleId: sale.id, uploadedAt: uploadedAt);
        return true;
      } catch (_) {
        // Still failing — fall through to markFailed.
      }
    }

    await _localDatasource.markFailed(
      saleId: sale.id,
      error: AppErrors.warningFrom(error),
      nextAttemptAt: code == AppErrors.dailyUploadLimit.code
          ? DailyUploadBudget.nextUtcMidnight()
          : transientNextAttemptAt(error),
    );
    return false;
  }

  Future<void> _markSaleDailyLimit(String saleId) async {
    await _localDatasource.markFailed(
      saleId: saleId,
      error: AppErrors.warningOf(AppErrors.dailyUploadLimit),
      nextAttemptAt: DailyUploadBudget.nextUtcMidnight(),
    );
  }

  @override
  Future<Result<List<SaleEntity>>> getTransactions({
    DateTime? rangeStart,
    DateTime? rangeEndExclusive,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final session = await _requireSession();
      return Result.success(
        await _localDatasource.getTransactions(
          userId: session.user.id,
          rangeStart: rangeStart,
          rangeEndExclusive: rangeEndExclusive,
          limit: limit,
          offset: offset,
        ),
      );
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<Set<String>>> findRefundedOriginalSaleIds(List<String> saleIds) async {
    try {
      final session = await _requireSession();
      return Result.success(
        await _localDatasource.findRefundedOriginalSaleIds(
          userId: session.user.id,
          saleIds: saleIds,
        ),
      );
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<SaleEntity>> refundSale(RefundSaleParams params) async {
    try {
      final reason = _optionalText(params.reason);
      if (reason == null) {
        return Result.failure('Enter a refund reason.');
      }

      final session = await _requireSession();
      final original = await _localDatasource.getSale(id: params.saleId, userId: session.user.id);
      if (original == null || original.eventType != LedgerEventType.sale) {
        return Result.failure('Original sale not found.');
      }

      final refund = SaleModel(
        id: _uuid.v4(),
        eventType: LedgerEventType.refund,
        originalSaleId: original.id,
        orderNo: '',
        deviceId: session.device.id,
        userId: session.user.id,
        vipUserId: original.vipUserId,
        vipNumber: original.vipNumber,
        items: original.items
            .map(
              (item) => SaleItemEntity(
                id: _uuid.v4(),
                productId: item.productId,
                service: item.service,
                quantity: item.quantity,
                price: item.price,
                total: item.total,
                note: item.note,
                requiresSettlement: item.requiresSettlement,
                supplierName: item.supplierName,
                supplierCost: item.supplierCost,
                techNo: item.techNo,
                techName: item.techName,
                commissionAmount: item.commissionAmount != null ? -item.commissionAmount! : null,
                serviceType: item.serviceType,
              ),
            )
            .toList(growable: false),
        subtotal: original.subtotal,
        discountType: original.discountType,
        discountValue: original.discountValue,
        discountAmount: original.discountAmount,
        total: original.total,
        paymentMethod: original.paymentMethod,
        receivedAmount: original.total,
        changeAmount: 0,
        note: original.note,
        reason: reason,
        createdAt: DateTime.now(),
        syncStatus: SaleSyncStatus.pending,
      );
      final persistedRefund = await _localDatasource.createRefund(refund);
      return Result.success(persistedRefund);
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  String? _validate(CreateSaleParams params) {
    if (params.items.isEmpty) {
      return 'Order has no products.';
    }
    if (params.items.any((item) => item.quantity <= 0 || item.product.effectivePrice < 0)) {
      return 'Order has invalid quantity or price.';
    }
    if (params.discountType == DiscountType.vip && _optionalText(params.vipNumber) == null) {
      return 'VIP discount requires a VIP number.';
    }
    if (!params.discountValue.isFinite || params.discountValue < 0) {
      return 'Invalid discount value.';
    }

    final subtotal = params.items.fold(0.0, (total, item) => total + item.total);
    if ((params.discountType == DiscountType.vip || params.discountType == DiscountType.percentage) &&
        params.discountValue > 100) {
      return 'Percentage discount cannot exceed 100%.';
    }
    if (params.discountType == DiscountType.finalAmount && params.discountValue > subtotal) {
      return 'Final amount due cannot exceed the subtotal.';
    }

    return null;
  }

  Future<AuthSessionModel> _requireSession() async {
    final session = await _authLocalDatasource.getSession();
    if (session == null) {
      throw StateError('Please sign in.');
    }

    return session;
  }

  @override
  Future<Map<String, double>> productSoldQuantities() async {
    final session = await _requireSession();
    return _localDatasource.productSoldQuantities(session.user.id);
  }

  @override
  Future<Result<void>> clearLocalSalesData() async {
    try {
      final session = await _requireSession();
      await _localDatasource.clearLocalSalesData(session.user.id);
      await CompanyFullReportCache.clearAll(_sharedPreferences);
      return Result.success(null);
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  String? _optionalText(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? null : text;
  }

  String _message(Object error) {
    if (error is StateError) {
      return error.message;
    }

    return error.toString();
  }
}
