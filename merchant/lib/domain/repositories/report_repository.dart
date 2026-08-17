import '../../core/common/result.dart';
import '../entities/local_report_entity.dart';

abstract class ReportRepository {
  Future<Result<LocalReportEntity>> getLocalReport({
    required ReportPeriod period,
    DateTime? rangeStart,
    DateTime? rangeEndExclusive,
  });
}
