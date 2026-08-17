import '../../entities/local_report_entity.dart';

class ReportPeriodParams {
  final ReportPeriod period;
  final DateTime? rangeStart;
  final DateTime? rangeEndExclusive;

  const ReportPeriodParams(
    this.period, {
    this.rangeStart,
    this.rangeEndExclusive,
  });
}
