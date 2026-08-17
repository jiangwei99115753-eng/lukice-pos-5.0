import '../../core/common/result.dart';
import '../entities/local_report_entity.dart';
import '../repositories/report_repository.dart';
import 'params/report_period_params.dart';
import 'usecase.dart';

class GetLocalReportUsecase extends Usecase<Result<LocalReportEntity>, ReportPeriodParams> {
  final ReportRepository _repository;

  GetLocalReportUsecase(this._repository);

  @override
  Future<Result<LocalReportEntity>> call(ReportPeriodParams params) {
    return _repository.getLocalReport(
      period: params.period,
      rangeStart: params.rangeStart,
      rangeEndExclusive: params.rangeEndExclusive,
    );
  }
}
