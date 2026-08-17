import '../../../domain/entities/local_report_entity.dart';
import '../../models/local_report_model.dart';

abstract class ReportLocalDatasource {
  Future<LocalReportModel> getLocalReport({
    required String userId,
    required ReportPeriod period,
    required DateTime rangeStart,
    required DateTime rangeEndExclusive,
  });
}
