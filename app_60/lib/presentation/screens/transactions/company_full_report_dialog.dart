import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_providers.dart';
import '../../../core/services/report/company_full_report_cache.dart';
import '../../../core/services/sales/lak_amount_input.dart';
import '../../../core/themes/app_sizes.dart';
import '../../../domain/entities/local_report_entity.dart';
import '../../providers/auth/auth_notifier.dart';
import '../../providers/locale/locale_notifier.dart';

/// Server-side company full report (multi-account / multi-device only).
class CompanyFullReportDialog extends ConsumerStatefulWidget {
  final ReportPeriod period;

  const CompanyFullReportDialog({super.key, required this.period});

  static Future<void> show(BuildContext context, ReportPeriod period) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => CompanyFullReportDialog(period: period),
    );
  }

  @override
  ConsumerState<CompanyFullReportDialog> createState() => _CompanyFullReportDialogState();
}

class _CompanyFullReportDialogState extends ConsumerState<CompanyFullReportDialog> {
  Map<String, dynamic>? _payload;
  String? _error;
  bool _loading = true;
  bool _fromCache = false;
  bool _printing = false;

  String get _apiPeriod => widget.period == ReportPeriod.thisMonth ? 'monthly' : 'daily';

  @override
  void initState() {
    super.initState();
    Future.microtask(_bootstrap);
  }

  Future<void> _bootstrap() async {
    final session = ref.read(authNotifierProvider).session;
    if (session == null || !session.canDownloadFullReport) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = ref.read(appStringsProvider).companyFullReportNoAccess;
      });
      return;
    }
    final prefs = ref.read(sharedPreferencesProvider);
    final dateKey = _defaultDateKey();
    final cached = CompanyFullReportCache.load(
      prefs,
      companyId: session.companyId,
      period: _apiPeriod,
      dateKey: dateKey,
      sessionUserId: session.user.id,
      canDownloadFullReport: session.canDownloadFullReport,
    );
    if (cached != null) {
      if (!mounted) return;
      setState(() {
        _payload = cached;
        _fromCache = true;
        _loading = false;
      });
      return;
    }
    await _download(force: true);
  }

  String _defaultDateKey() {
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    if (widget.period == ReportPeriod.thisMonth) {
      return '${now.year}-${two(now.month)}';
    }
    return '${now.year}-${two(now.month)}-${two(now.day)}';
  }

  Future<void> _download({bool force = false}) async {
    final session = ref.read(authNotifierProvider).session;
    final s = ref.read(appStringsProvider);
    if (session == null || !session.canDownloadFullReport) {
      setState(() {
        _loading = false;
        _error = s.companyFullReportNoAccess;
        _payload = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ref.read(billingRemoteDatasourceProvider).downloadCompanyReport(
            token: session.token,
            period: _apiPeriod,
            dateKey: _defaultDateKey(),
          );
      final prefs = ref.read(sharedPreferencesProvider);
      await CompanyFullReportCache.save(
        prefs,
        companyId: '${data['companyId'] ?? session.companyId}',
        period: _apiPeriod,
        dateKey: '${data['dateKey'] ?? _defaultDateKey()}',
        sessionUserId: session.user.id,
        payload: data,
      );
      if (!mounted) return;
      setState(() {
        _loading = false;
        _fromCache = false;
        _payload = data;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
        if (force) {
          _payload = null;
        }
      });
    }
  }

  Future<void> _print() async {
    final text = '${_payload?['reportText'] ?? ''}'.trim();
    if (text.isEmpty || _printing) return;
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
    final title = widget.period == ReportPeriod.thisMonth
        ? s.companyFullMonthlyReport
        : s.companyFullDailyReport;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final height = MediaQuery.sizeOf(context).height * 0.82;
    final summary = _payload?['summary'];
    final summaryMap = summary is Map ? Map<String, dynamic>.from(summary) : const <String, dynamic>{};
    final reportText = '${_payload?['reportText'] ?? ''}';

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
                  onPressed: _loading ? null : () => _download(force: true),
                  icon: const Icon(Icons.cloud_download_outlined),
                ),
                FilledButton.icon(
                  onPressed: _loading || reportText.trim().isEmpty || _printing ? null : _print,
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
                : _error != null && _payload == null
                    ? Center(child: Padding(
                        padding: const EdgeInsets.all(AppSizes.padding),
                        child: Text(_error!, textAlign: TextAlign.center),
                      ))
                    : ListView(
                        padding: EdgeInsets.fromLTRB(
                          AppSizes.padding,
                          0,
                          AppSizes.padding,
                          bottom + AppSizes.padding,
                        ),
                        children: [
                          Text(
                            '${_payload?['companyDisplayName'] ?? ''} · ${_payload?['dateKey'] ?? ''}'
                                .trim(),
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Theme.of(context).colorScheme.outline,
                                ),
                          ),
                          Text(
                            _fromCache ? s.companyFullReportCachedHint : s.companyFullReportServerHint,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(context).colorScheme.outline,
                                ),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _error!,
                              style: TextStyle(color: Theme.of(context).colorScheme.error),
                            ),
                          ],
                          const SizedBox(height: AppSizes.padding),
                          if (summaryMap.isNotEmpty) ...[
                            _Metric(
                              title: s.sale,
                              value: LakAmountInput.formatLak(_num(summaryMap['salesGross'])),
                              subtitle: s.salesCount(_int(summaryMap['saleCount'])),
                            ),
                            _Metric(
                              title: s.refunds,
                              value: LakAmountInput.formatLak(_num(summaryMap['refunds'])),
                              subtitle: s.refundsCount(_int(summaryMap['refundCount'])),
                            ),
                            _Metric(
                              title: s.netSales,
                              value: LakAmountInput.formatLak(_num(summaryMap['salesNet'])),
                              subtitle: s.salesMinusRefunds,
                              emphasize: true,
                            ),
                            _Metric(
                              title: s.expensesTitle,
                              value: LakAmountInput.formatLak(_num(summaryMap['expenseTotal'])),
                              subtitle: '',
                            ),
                            const SizedBox(height: AppSizes.padding),
                          ],
                          SelectableText(
                            reportText.isEmpty ? s.noSalesInPeriod : reportText,
                            style: const TextStyle(fontFamily: 'monospace', fontSize: 12, height: 1.35),
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  double _num(dynamic v) => (v is num) ? v.toDouble() : double.tryParse('$v') ?? 0;

  int _int(dynamic v) => (v is num) ? v.toInt() : int.tryParse('$v') ?? 0;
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
        subtitle: subtitle.isEmpty ? null : Text(subtitle),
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
