import '../../core/common/result.dart';
import '../../domain/entities/sync_queue_item_entity.dart';
import '../../domain/entities/sync_status_entity.dart';
import '../../domain/repositories/sync_repository.dart';
import '../datasources/interfaces/auth_datasource.dart';
import '../datasources/interfaces/sync_datasource.dart';

class SyncRepositoryImpl implements SyncRepository {
  final SyncLocalDatasource _localDatasource;
  final AuthLocalDatasource _authLocalDatasource;

  SyncRepositoryImpl({
    required SyncLocalDatasource localDatasource,
    required AuthLocalDatasource authLocalDatasource,
  })  : _localDatasource = localDatasource,
        _authLocalDatasource = authLocalDatasource;

  @override
  Future<Result<SyncStatusEntity>> getStatus() async {
    try {
      final session = await _authLocalDatasource.getSession();
      if (session == null) {
        return Result.failure('Please sign in.');
      }

      final status = await _localDatasource.getStatus(session.user.id);
      return Result.success(status.toEntity());
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<List<SyncQueueItemEntity>>> listFailedItems() async {
    try {
      final session = await _authLocalDatasource.getSession();
      if (session == null) {
        return Result.failure('Please sign in.');
      }

      final items = await _localDatasource.listFailedItems(session.user.id);
      return Result.success(items.map((item) => item.toEntity()).toList(growable: false));
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<List<SyncQueueItemEntity>>> listUnuploadedItems() async {
    try {
      final session = await _authLocalDatasource.getSession();
      if (session == null) {
        return Result.failure('Please sign in.');
      }

      final items = await _localDatasource.listUnuploadedItems(session.user.id);
      return Result.success(items.map((item) => item.toEntity()).toList(growable: false));
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<void>> retryFailedItems() async {
    try {
      final session = await _authLocalDatasource.getSession();
      if (session == null) {
        return Result.failure('Please sign in.');
      }

      await _localDatasource.retryFailedItems(session.user.id);
      return Result.success(null);
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<void>> markAttempt(DateTime attemptedAt) async {
    try {
      await _localDatasource.markAttempt(attemptedAt);
      return Result.success(null);
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<void>> markCompleted(DateTime completedAt) async {
    try {
      await _localDatasource.markCompleted(completedAt);
      return Result.success(null);
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  String _message(Object error) {
    if (error is StateError) {
      return error.message;
    }

    return error.toString();
  }
}
