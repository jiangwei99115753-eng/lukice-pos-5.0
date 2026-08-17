import 'package:uuid/uuid.dart';

import '../../core/common/result.dart';
import '../../core/config/app_config.dart';
import '../../core/errors/app_error_codes.dart';
import '../../core/services/exchange/fx_currency.dart';
import '../../domain/entities/fx_exchange_entity.dart';
import '../datasources/interfaces/auth_datasource.dart';
import '../datasources/local/fx_exchange_local_datasource.dart';
import '../datasources/remote/fx_exchange_remote_datasource.dart';
import '../models/fx_exchange_model.dart';

class FxExchangeRepository {
  static const _uuid = Uuid();

  final FxExchangeLocalDatasource _local;
  final FxExchangeRemoteDatasource _remote;
  final AuthLocalDatasource _authLocal;

  FxExchangeRepository({
    required FxExchangeLocalDatasource local,
    required FxExchangeRemoteDatasource remote,
    required AuthLocalDatasource authLocal,
  })  : _local = local,
        _remote = remote,
        _authLocal = authLocal;

  Future<Result<FxExchangeEntity>> recordExchange({
    required String businessDate,
    required FxCurrency fromCurrency,
    required double fromAmount,
    required FxCurrency toCurrency,
    required double toAmount,
    double? fromRateToLak,
    double? toRateToLak,
    required String rateSource,
    String? note,
  }) async {
    try {
      if (!fromAmount.isFinite || fromAmount <= 0) {
        return Result.failure('From amount must be > 0');
      }
      if (!toAmount.isFinite || toAmount <= 0) {
        return Result.failure('To amount must be > 0');
      }
      if (fromCurrency == toCurrency) {
        return Result.failure('Currencies must differ');
      }

      final session = await _authLocal.getSession();
      if (session == null) {
        return Result.failure('Not signed in');
      }

      final model = FxExchangeModel(
        id: _uuid.v4(),
        eventType: FxExchangeEventType.exchange,
        deviceId: session.device.id,
        userId: session.user.id,
        businessDate: businessDate,
        fromCurrency: fromCurrency.code,
        fromAmount: fromAmount,
        toCurrency: toCurrency.code,
        toAmount: toAmount,
        fromRateToLak: fromRateToLak,
        toRateToLak: toRateToLak,
        rateSource: rateSource,
        note: note,
        createdAt: DateTime.now().toUtc(),
        syncStatus: FxExchangeSyncStatus.pending,
      );
      final saved = await _local.create(model);
      return Result.success(saved);
    } catch (e) {
      return Result.failure('$e');
    }
  }

  Future<Result<FxExchangeEntity>> refundExchange({
    required String exchangeId,
    required String reason,
  }) async {
    try {
      final trimmed = reason.trim();
      if (trimmed.isEmpty) {
        return Result.failure('Refund reason is required');
      }
      final session = await _authLocal.getSession();
      if (session == null) {
        return Result.failure('Not signed in');
      }
      final original = await _local.getById(exchangeId);
      if (original == null) {
        return Result.failure('Exchange not found');
      }
      if (original.isRefund) {
        return Result.failure('Cannot refund a refund');
      }
      if (original.userId != session.user.id) {
        return Result.failure('Exchange belongs to another account');
      }
      final existing = await _local.findRefundFor(exchangeId);
      if (existing != null) {
        return Result.failure('Already refunded');
      }

      // Reverse legs: customer gets back what they paid in, returns what they received.
      final model = FxExchangeModel(
        id: _uuid.v4(),
        eventType: FxExchangeEventType.refund,
        originalExchangeId: original.id,
        deviceId: session.device.id,
        userId: session.user.id,
        businessDate: original.businessDate,
        fromCurrency: original.toCurrency,
        fromAmount: original.toAmount,
        toCurrency: original.fromCurrency,
        toAmount: original.fromAmount,
        fromRateToLak: original.toRateToLak,
        toRateToLak: original.fromRateToLak,
        rateSource: original.rateSource,
        reason: trimmed,
        createdAt: DateTime.now().toUtc(),
        syncStatus: FxExchangeSyncStatus.pending,
      );
      final saved = await _local.create(model);
      return Result.success(saved);
    } catch (e) {
      return Result.failure('$e');
    }
  }

  Future<Result<List<FxExchangeEntity>>> listForRange({
    DateTime? rangeStart,
    DateTime? rangeEndExclusive,
    int limit = 100,
  }) async {
    try {
      final session = await _authLocal.getSession();
      if (session == null) {
        return Result.failure('Not signed in');
      }
      final rows = await _local.listForUser(
        userId: session.user.id,
        rangeStart: rangeStart,
        rangeEndExclusive: rangeEndExclusive,
        limit: limit,
      );
      return Result.success(rows);
    } catch (e) {
      return Result.failure('$e');
    }
  }

  Future<Result<Set<String>>> refundedIds() async {
    try {
      final session = await _authLocal.getSession();
      if (session == null) {
        return Result.failure('Not signed in');
      }
      final ids = await _local.refundedOriginalIds(userId: session.user.id);
      return Result.success(ids);
    } catch (e) {
      return Result.failure('$e');
    }
  }

  Future<Result<List<FxExchangeEntity>>> listRecent({int limit = 30}) async {
    try {
      final session = await _authLocal.getSession();
      if (session == null) {
        return Result.failure('Not signed in');
      }
      final rows = await _local.listRecent(userId: session.user.id, limit: limit);
      return Result.success(rows);
    } catch (e) {
      return Result.failure('$e');
    }
  }

  Future<Result<int>> syncPending() async {
    if (!AppConfig.isApiConfigured) {
      return Result.success(0);
    }
    try {
      final session = await _authLocal.getSession();
      if (session == null) {
        return Result.failure('Not signed in');
      }
      final pending = await _local.getPending(userId: session.user.id);
      var uploaded = 0;
      for (final exchange in pending) {
        try {
          final uploadedAt = await _remote.uploadExchange(
            token: session.token,
            exchange: exchange,
          );
          await _local.markSynced(id: exchange.id, uploadedAt: uploadedAt);
          uploaded++;
        } catch (e) {
          final code = AppErrors.normalize('$e');
          await _local.markFailed(id: exchange.id, error: '$e');
          if (code == AppErrors.dailyUploadLimit.code) {
            return Result.failureCode(AppErrors.dailyUploadLimit);
          }
        }
      }
      return Result.success(uploaded);
    } catch (e) {
      return Result.failure('$e');
    }
  }
}
