import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_providers.dart';
import '../../../core/services/sales/lak_amount_input.dart';
import '../../../core/themes/app_sizes.dart';
import '../../../domain/entities/local_report_entity.dart';
import '../../../domain/entities/sale_entity.dart';
import '../../../domain/usecases/params/report_period_params.dart';
import '../../../domain/usecases/report_usecases.dart';
import '../../providers/locale/locale_notifier.dart';

/// Today / this-month sales report from local SQLite, with optional front print.
class LocalSalesReportDialog extends ConsumerStatefulWidget {
  final ReportPeriod period;

  const LocalSalesReportDialog({super.key, required this.period});

  static Future<void> show(BuildContext context, ReportPeriod period) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => LocalSalesReportDialog(period: period),
    );
  }

  @override
  ConsumerState<LocalSalesReportDialog> createState() => _LocalSalesReportDialogState();
}

class _LocalSalesReportDialogState extends ConsumerState<LocalSalesReportDialog> {
  LocalReportEntity? _report;
  String? _error;
  bool _loading = true;
  bool _printing = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await GetLocalReportUsecase(ref.read(reportRepositoryProvider)).call(
      ReportPeriodParams(widget.period),
    );
    if (!mounted) return;
    if (result.isFailure) {
      setState(() {
        _loading = false;
        _error = result.error;
      });
      return;
    }
    setState(() {
      _loading = false;
      _report = result.data;
    });
  }

  Future<void> _print() async {
    final report = _report;
    if (report == null || _printing) return;
    final s = ref.read(appStringsProvider);
    final printer = ref.read(printerRepositoryProvider);
    if (printer.frontPrinter == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.noFrontPrinterForReport)),
      );
      return;
    }
    setState(() => _printing = true);
    final text = _buildPrintText(s, report);
    final result = await printer.printPlainText(text);
    if (!mounted) return;
    setState(() => _printing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.isSuccess ? s.reportPrinted : (result.error ?? s.reportPrinted)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final title = widget.period == ReportPeriod.today ? s.salesDailyReport : s.salesMonthlyReport;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final height = MediaQuery.sizeOf(context).height * 0.78;

    return SizedBox(
      height: height,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSizes.padding, 0, AppSizes.paddingSmall, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: s.refresh,
                  onPressed: _loading ? null : _load,
                  icon: const Icon(Icons.refresh),
                ),
                FilledButton.icon(
                  onPressed: _loading || _report == null || _printing ? null : _print,
                  icon: _printing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.print_outlined, size: 18),
                  label: Text(_printing ? s.printing : s.printReport),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!))
                    : _report == null
                        ? Center(child: Text(s.noSalesInPeriod))
                        : ListView(
                            padding: EdgeInsets.fromLTRB(
                              AppSizes.padding,
                              0,
                              AppSizes.padding,
                              bottom + AppSizes.padding,
                            ),
                            children: [
                              Text(
                                _rangeLabel(s, _report!.rangeStart, _report!.rangeEndExclusive),
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: Theme.of(context).colorScheme.outline,
                                    ),
                              ),
                              const SizedBox(height: AppSizes.padding),
                              _Metric(
                                title: s.sale,
                                value: LakAmountInput.formatLak(_report!.saleTotal),
                                subtitle: s.salesCount(_report!.saleCount),
                              ),
                              _Metric(
                                title: s.refunds,
                                value: LakAmountInput.formatLak(_report!.refundTotal),
                                subtitle: s.refundsCount(_report!.refundCount),
                              ),
                              _Metric(
                                title: s.netSales,
                                value: LakAmountInput.formatLak(_report!.netSales),
                                subtitle: s.salesMinusRefunds,
                                emphasize: true,
                              ),
                              if (_report!.salePayments.isNotEmpty) ...[
                                const SizedBox(height: AppSizes.padding),
                                Text(
                                  s.salesByPayment,
                                  style: const TextStyle(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 8),
                                ..._report!.salePayments.map(
                                  (p) => ListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(_paymentLabel(s, p.paymentMethod)),
                                    subtitle: Text(s.salesCount(p.count)),
                                    trailing: Text(
                                      LakAmountInput.formatLak(p.total),
                                      style: const TextStyle(fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ),
                              ],
                              if (_report!.technicianReports.isNotEmpty) ...[
                                const SizedBox(height: AppSizes.padding),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      s.techPayrollReport,
                                      style: const TextStyle(fontWeight: FontWeight.w800),
                                    ),
                                    Text(
                                      LakAmountInput.formatLak(_report!.totalTechnicianActualPay),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: Theme.of(context).colorScheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ..._report!.technicianReports.map(
                                  (tech) => Card(
                                    margin: const EdgeInsets.symmetric(vertical: 4),
                                    child: Padding(
                                      padding: const EdgeInsets.all(AppSizes.paddingSmall),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                '[${tech.techNo}] ${tech.techName}',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15,
                                                ),
                                              ),
                                              Text(
                                                LakAmountInput.formatLak(tech.actualPay),
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 15,
                                                  color: Theme.of(context).colorScheme.primary,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              Text('${s.turnService}: ${tech.turnCount}'),
                                              const SizedBox(width: 12),
                                              Text('${s.requestService}: ${tech.requestCount}'),
                                              if (tech.refundCount > 0) ...[
                                                const SizedBox(width: 12),
                                                Text(
                                                  '${s.refunds}: ${tech.refundCount}',
                                                  style: const TextStyle(color: Colors.red),
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                '${s.grossCommission}: ${LakAmountInput.formatLak(tech.totalCommission)}',
                                                style: Theme.of(context).textTheme.bodySmall,
                                              ),
                                              if (tech.advanceAmount > 0)
                                                Text(
                                                  '${s.techAdvance}: -${LakAmountInput.formatLak(tech.advanceAmount)}',
                                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                        color: Colors.red,
                                                      ),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
          ),
        ],
      ),
    );
  }

  String _buildPrintText(dynamic s, LocalReportEntity report) {
    final title = widget.period == ReportPeriod.today ? s.salesDailyReport : s.salesMonthlyReport;
    final buf = StringBuffer()
      ..writeln(title)
      ..writeln(_rangeLabel(s, report.rangeStart, report.rangeEndExclusive))
      ..writeln('------------------------------')
      ..writeln('${s.sale}: ${LakAmountInput.formatLak(report.saleTotal)} (${s.salesCount(report.saleCount)})')
      ..writeln('${s.refunds}: ${LakAmountInput.formatLak(report.refundTotal)} (${s.refundsCount(report.refundCount)})')
      ..writeln('${s.netSales}: ${LakAmountInput.formatLak(report.netSales)}')
      ..writeln('------------------------------');
    if (report.salePayments.isNotEmpty) {
      buf.writeln(s.salesByPayment);
      for (final p in report.salePayments) {
        buf.writeln(
          '${_paymentLabel(s, p.paymentMethod)}: ${LakAmountInput.formatLak(p.total)} (${p.count})',
        );
      }
      buf.writeln('------------------------------');
    }

    if (report.technicianReports.isNotEmpty) {
      buf
        ..writeln('==============================')
        ..writeln(s.techPayrollReport)
        ..writeln('------------------------------');

      for (final t in report.technicianReports) {
        buf
          ..writeln('[${t.techNo}] ${t.techName}')
          ..writeln('${s.turnService}: ${t.turnCount} | ${s.requestService}: ${t.requestCount} (${s.salesCount(t.totalOrders)})')
          ..writeln('${s.servicesTotal}: ${LakAmountInput.formatLak(t.totalServiceAmount)}')
          ..writeln('${s.grossCommission}: ${LakAmountInput.formatLak(t.totalCommission)}');
        if (t.refundCommission > 0) {
          buf.writeln('${s.refunds}: -${LakAmountInput.formatLak(t.refundCommission)}');
        }
        if (t.advanceAmount > 0) {
          buf.writeln('${s.techAdvance}: -${LakAmountInput.formatLak(t.advanceAmount)}');
        }
        buf
          ..writeln('${s.actualPaid}: ${LakAmountInput.formatLak(t.actualPay)}')
          ..writeln('${s.techSignature}: ____________')
          ..writeln('------------------------------');
      }

      buf
        ..writeln(s.technicianSummary)
        ..writeln('${s.grossCommission}: ${LakAmountInput.formatLak(report.totalTechnicianCommission)}')
        ..writeln('${s.techAdvance}: -${LakAmountInput.formatLak(report.totalTechnicianAdvance)}')
        ..writeln('${s.actualPaid}: ${LakAmountInput.formatLak(report.totalTechnicianActualPay)}')
        ..writeln('==============================');
    }

    return buf.toString();
  }

  String _rangeLabel(dynamic s, DateTime start, DateTime endExclusive) {
    final end = endExclusive.subtract(const Duration(days: 1));
    String two(int value) => value.toString().padLeft(2, '0');
    final startLabel = '${start.year}-${two(start.month)}-${two(start.day)}';
    final endLabel = '${end.year}-${two(end.month)}-${two(end.day)}';
    return startLabel == endLabel ? s.periodSingle(startLabel) : s.periodRange(startLabel, endLabel);
  }

  String _paymentLabel(dynamic s, PaymentMethod method) {
    return switch (method) {
      PaymentMethod.cash => s.cash,
      PaymentMethod.card => s.card,
      PaymentMethod.transfer => s.transfer,
    };
  }
}

class _Metric extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final bool emphasize;

  const _Metric({
    required this.title,
    required this.value,
    required this.subtitle,
    this.emphasize = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: emphasize ? 18 : 16,
            color: emphasize ? Theme.of(context).colorScheme.primary : null,
          ),
        ),
      ),
    );
  }
}
