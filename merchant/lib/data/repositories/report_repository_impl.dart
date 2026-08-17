import '../../core/common/result.dart';
import '../../domain/entities/local_report_entity.dart';
import '../../domain/repositories/report_repository.dart';
import '../datasources/interfaces/auth_datasource.dart';
import '../datasources/interfaces/report_datasource.dart';

class ReportRepositoryImpl implements ReportRepository {
  final ReportLocalDatasource _localDatasource;
  final AuthLocalDatasource _authLocalDatasource;

  ReportRepositoryImpl({
    required ReportLocalDatasource localDatasource,
    required AuthLocalDatasource authLocalDatasource,
  })  : _localDatasource = localDatasource,
        _authLocalDatasource = authLocalDatasource;

  @override
  Future<Result<LocalReportEntity>> getLocalReport({
    required ReportPeriod period,
    DateTime? rangeStart,
    DateTime? rangeEndExclusive,
  }) async {
    try {
      final session = await _authLocalDatasource.getSession();
      if (session == null) {
        return Result.failure('Please sign in.');
      }

      final range = resolveReportRange(
        period,
        rangeStart: rangeStart,
        rangeEndExclusive: rangeEndExclusive,
      );
      final report = await _localDatasource.getLocalReport(
        userId: session.user.id,
        period: period,
        rangeStart: range.start,
        rangeEndExclusive: range.endExclusive,
      );

      return Result.success(report.toEntity());
    } catch (error) {
      if (error is StateError) {
        return Result.failure(error.message);
      }

      return Result.failure(error.toString());
    }
  }

  static ({DateTime start, DateTime endExclusive}) resolveReportRange(
    ReportPeriod period, {
    DateTime? now,
    DateTime? rangeStart,
    DateTime? rangeEndExclusive,
  }) {
    if (period == ReportPeriod.custom) {
      if (rangeStart == null || rangeEndExclusive == null) {
        throw StateError('Select a custom date range.');
      }

      return (start: rangeStart, endExclusive: rangeEndExclusive);
    }

    final localNow = (now ?? DateTime.now()).toLocal();
    final today = DateTime(localNow.year, localNow.month, localNow.day);
    final endExclusive = today.add(const Duration(days: 1));

    return switch (period) {
      ReportPeriod.today => (start: today, endExclusive: endExclusive),
      ReportPeriod.thisWeek => (
          start: today.subtract(Duration(days: today.weekday - 1)),
          endExclusive: endExclusive,
        ),
      ReportPeriod.thisMonth => (
          start: DateTime(localNow.year, localNow.month, 1),
          endExclusive: endExclusive,
        ),
      ReportPeriod.custom => (start: rangeStart!, endExclusive: rangeEndExclusive!),
    };
  }
}
