import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/menu/menu_localized_text.dart';
import '../../../core/services/sales/lak_amount_input.dart';
import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_sizes.dart';
import '../../../core/utils/sale_display_label.dart';
import '../../../domain/entities/fx_exchange_entity.dart';
import '../../../domain/entities/local_report_entity.dart';
import '../../../domain/entities/sale_entity.dart';
import '../../providers/locale/locale_notifier.dart';
import '../../providers/transactions/transactions_notifier.dart';
import '../../providers/transactions/transactions_state.dart';
import '../../widgets/app_date_range_filter.dart';
import '../../widgets/app_empty_state.dart';
import '../../providers/auth/auth_notifier.dart';
import 'company_full_report_dialog.dart';
import 'local_sales_report_dialog.dart';

class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(transactionsNotifierProvider);
    final notifier = ref.read(transactionsNotifierProvider.notifier);
    final s = ref.watch(appStringsProvider);
    final session = ref.watch(authNotifierProvider.select((a) => a.session));
    final canFullReport = session?.canDownloadFullReport == true;

    final reportBtnStyle = OutlinedButton.styleFrom(
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      minimumSize: const Size(0, 32),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: Theme.of(context).textTheme.labelMedium,
    );
    final fullReportBtnStyle = FilledButton.styleFrom(
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      minimumSize: const Size(0, 32),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: Theme.of(context).textTheme.labelMedium,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(s.transactionsTitle),
      ),
      body: Column(
        children: [
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.padding),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: reportBtnStyle,
                    onPressed: () => LocalSalesReportDialog.show(context, ReportPeriod.today),
                    child: Text(
                      s.salesDailyReport,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton(
                    style: reportBtnStyle,
                    onPressed: () => LocalSalesReportDialog.show(context, ReportPeriod.thisMonth),
                    child: Text(
                      s.salesMonthlyReport,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (canFullReport) ...[
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.padding),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.tonal(
                      style: fullReportBtnStyle,
                      onPressed: () => CompanyFullReportDialog.show(context, ReportPeriod.today),
                      child: Text(
                        s.companyFullDailyReport,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: FilledButton.tonal(
                      style: fullReportBtnStyle,
                      onPressed: () =>
                          CompanyFullReportDialog.show(context, ReportPeriod.thisMonth),
                      child: Text(
                        s.companyFullMonthlyReport,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 6),
          AppDateRangeFilter(
            preset: state.filterPreset,
            rangeStart: state.rangeStart,
            rangeEndExclusive: state.rangeEndExclusive,
            onPresetSelected: (preset) {
              if (preset == AppDateFilterPreset.custom) {
                return;
              }
              notifier.applyPreset(preset);
            },
            onPickCustomRange: () async {
              final picked = await showAppDateRangePicker(
                context,
                initialStart: state.rangeStart,
                initialEndInclusive: state.rangeEndExclusive?.subtract(const Duration(days: 1)),
              );
              if (picked == null) {
                return;
              }
              await notifier.applyCustomRange(picked.start, picked.end);
            },
          ),
          Expanded(
            child: _TransactionsBody(
              state: state,
              onRefresh: notifier.load,
              onLoadMore: notifier.loadMore,
              onRefundSale: (sale) async {
                final reason = await RefundReasonDialog.show(
                  context,
                  orderNo: sale.orderNo,
                  note: sale.note,
                  amountText: LakAmountInput.formatLak(sale.total),
                );
                if (reason == null) return;
                await notifier.refund(saleId: sale.id, reason: reason);
              },
              onPrintSale: (sale) async {
                final printed = await notifier.reprint(sale);
                if (printed && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(s.receiptSent)),
                  );
                }
              },
              onRefundFx: (fx) async {
                final summary = _fxSummary(fx);
                final reason = await RefundReasonDialog.show(
                  context,
                  orderNo: fx.id.substring(0, 8).toUpperCase(),
                  note: summary,
                  amountText: summary,
                );
                if (reason == null) return;
                await notifier.refundFx(exchangeId: fx.id, reason: reason);
              },
              onPrintFx: (fx) async {
                final printed = await notifier.reprintFx(fx);
                if (printed && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(s.receiptSent)),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionsBody extends ConsumerWidget {
  final TransactionsState state;
  final Future<void> Function() onRefresh;
  final Future<void> Function() onLoadMore;
  final ValueChanged<SaleEntity> onRefundSale;
  final ValueChanged<SaleEntity> onPrintSale;
  final ValueChanged<FxExchangeEntity> onRefundFx;
  final ValueChanged<FxExchangeEntity> onPrintFx;

  const _TransactionsBody({
    required this.state,
    required this.onRefresh,
    required this.onLoadMore,
    required this.onRefundSale,
    required this.onPrintSale,
    required this.onRefundFx,
    required this.onPrintFx,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    if (state.isLoading && state.transactions.isEmpty && state.fxExchanges.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final refundByOriginalId = <String, SaleEntity>{
      for (final item in state.transactions)
        if (item.eventType == LedgerEventType.refund && item.originalSaleId != null)
          item.originalSaleId!: item,
    };
    final fxRefundByOriginalId = <String, FxExchangeEntity>{
      for (final item in state.fxExchanges)
        if (item.isRefund && item.originalExchangeId != null) item.originalExchangeId!: item,
    };

    final timeline = state.timeline;

    return Column(
      children: [
        if (state.isSyncing ||
            state.isRefunding ||
            state.printingSaleId != null ||
            state.printingFxId != null ||
            state.isLoadingMore)
          const LinearProgressIndicator(),
        if (state.error != null) _ErrorBanner(message: state.error!),
        Expanded(
          child: timeline.isEmpty
              ? AppEmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: s.noTransactions,
                  message: state.error ?? s.noTransactionsFilter,
                )
              : NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification.metrics.pixels >= notification.metrics.maxScrollExtent - 200) {
                      onLoadMore();
                    }
                    return false;
                  },
                  child: RefreshIndicator(
                    onRefresh: onRefresh,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(AppSizes.padding),
                      itemCount: timeline.length + (state.hasMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index >= timeline.length) {
                          return const Padding(
                            padding: EdgeInsets.all(AppSizes.padding),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }

                        final row = timeline[index];
                        if (row is SaleTimelineItem) {
                          final sale = row.sale;
                          final linkedRefund = refundByOriginalId[sale.id];
                          final isRefunded =
                              state.refundedSaleIds.contains(sale.id) || linkedRefund != null;
                          return _TransactionCard(
                            transaction: sale,
                            linkedRefund: linkedRefund,
                            isRefunded: isRefunded,
                            isRefunding: state.isRefunding,
                            isPrinting: state.printingSaleId == sale.id ||
                                (linkedRefund != null && state.printingSaleId == linkedRefund.id),
                            onRefund: () => onRefundSale(sale),
                            onPrint: () => onPrintSale(linkedRefund ?? sale),
                          );
                        }

                        final fx = (row as FxTimelineItem).exchange;
                        final linkedRefund = fxRefundByOriginalId[fx.id];
                        final isRefunded =
                            state.refundedFxIds.contains(fx.id) || linkedRefund != null;
                        return _FxTransactionCard(
                          exchange: fx,
                          linkedRefund: linkedRefund,
                          isRefunded: isRefunded,
                          isRefunding: state.isRefunding,
                          isPrinting: state.printingFxId == fx.id ||
                              (linkedRefund != null && state.printingFxId == linkedRefund.id),
                          onRefund: () => onRefundFx(fx),
                          onPrint: () => onPrintFx(linkedRefund ?? fx),
                        );
                      },
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _FxTransactionCard extends ConsumerWidget {
  final FxExchangeEntity exchange;
  final FxExchangeEntity? linkedRefund;
  final bool isRefunded;
  final bool isRefunding;
  final bool isPrinting;
  final VoidCallback onRefund;
  final VoidCallback onPrint;

  const _FxTransactionCard({
    required this.exchange,
    required this.linkedRefund,
    required this.isRefunded,
    required this.isRefunding,
    required this.isPrinting,
    required this.onRefund,
    required this.onPrint,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final summary = _fxSummary(exchange);
    final idShort = exchange.id.substring(0, 8).toUpperCase();

    return Card(
      margin: const EdgeInsets.only(bottom: AppSizes.padding),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: isRefunded
              ? Theme.of(context).colorScheme.errorContainer
              : AppColors.brand.withValues(alpha: 0.14),
          child: Icon(
            isRefunded ? Icons.undo : Icons.currency_exchange,
            color: isRefunded ? Theme.of(context).colorScheme.error : AppColors.brand,
          ),
        ),
        title: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.exchangeRates,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    idShort,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    summary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          height: 1.2,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${isRefunded ? '-' : ''}${_fxAmount(exchange.toAmount, exchange.toCurrency)} ${exchange.toCurrency}',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: isRefunded ? Theme.of(context).colorScheme.error : null,
              ),
            ),
          ],
        ),
        subtitle: Text(
          '${_fxDateTime(exchange.createdAt)} · ${isRefunded ? s.refunded : s.exchangeRates}'
          '${linkedRefund == null ? '' : ' · ${s.refund} ${linkedRefund!.id.substring(0, 8).toUpperCase()}'}',
        ),
        children: [
          _DetailRow(label: s.fxReceived, value: '${_fxAmount(exchange.fromAmount, exchange.fromCurrency)} ${exchange.fromCurrency}'),
          _DetailRow(label: s.fxPaid, value: '${_fxAmount(exchange.toAmount, exchange.toCurrency)} ${exchange.toCurrency}'),
          if (linkedRefund?.reason != null) _DetailRow(label: s.refundReason, value: linkedRefund!.reason!),
          if (linkedRefund != null)
            _DetailRow(label: s.refundNo, value: linkedRefund!.id.substring(0, 8).toUpperCase()),
          Padding(
            padding: const EdgeInsets.all(AppSizes.padding),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: isPrinting ? null : onPrint,
                  icon: const Icon(Icons.print_outlined),
                  label: Text(isPrinting ? s.printing : isRefunded ? s.reprintRefund : s.reprintReceipt),
                ),
                if (!isRefunded) ...[
                  const SizedBox(width: AppSizes.paddingSmall),
                  OutlinedButton.icon(
                    onPressed: isRefunding ? null : onRefund,
                    icon: const Icon(Icons.undo),
                    label: Text(s.refundOrder),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _fxSummary(FxExchangeEntity fx) {
  return '${_fxAmount(fx.fromAmount, fx.fromCurrency)} ${fx.fromCurrency} → '
      '${_fxAmount(fx.toAmount, fx.toCurrency)} ${fx.toCurrency}';
}

String _fxAmount(double amount, String currency) {
  if (currency.toUpperCase() == 'LAK') {
    return LakAmountInput.formatLak(amount);
  }
  if (amount >= 100) return amount.toStringAsFixed(0);
  if (amount >= 1) return amount.toStringAsFixed(2);
  return amount.toStringAsFixed(4);
}

String _fxDateTime(DateTime value) {
  final local = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
}

class _TransactionCard extends ConsumerWidget {
  final SaleEntity transaction;
  final SaleEntity? linkedRefund;
  final bool isRefunded;
  final bool isRefunding;
  final bool isPrinting;
  final VoidCallback onRefund;
  final VoidCallback onPrint;

  const _TransactionCard({
    required this.transaction,
    required this.linkedRefund,
    required this.isRefunded,
    required this.isRefunding,
    required this.isPrinting,
    required this.onRefund,
    required this.onPrint,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final menuLocale = ref.watch(menuLocaleProvider);
    final table = SaleDisplayLabel.tableFromNote(transaction.note);
    final orderShort = SaleDisplayLabel.lastFour(transaction.orderNo);
    final names = SaleDisplayLabel.itemsSummary(
      transaction.items.map(
        (item) => MenuLocalizedText.resolve(item.service, menuLocale),
      ),
    );
    final compact = AppSizes.isCompact(context);
    final nameMaxLines = table != null ? 1 : (compact ? 1 : 2);

    return Card(
      margin: const EdgeInsets.only(bottom: AppSizes.padding),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: isRefunded
              ? Theme.of(context).colorScheme.errorContainer
              : AppColors.success.withValues(alpha: 0.14),
          child: Icon(
            isRefunded ? Icons.undo : Icons.receipt_long_outlined,
            color: isRefunded ? Theme.of(context).colorScheme.error : AppColors.success,
          ),
        ),
        title: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (table != null)
                    Text(
                      s.tableLabel(table),
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  Text(
                    orderShort,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: table != null ? 13 : 15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (names.isNotEmpty)
                    Text(
                      names,
                      maxLines: nameMaxLines,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            height: 1.2,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${isRefunded ? '-' : ''}${LakAmountInput.formatLak(transaction.total)}',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: isRefunded ? Theme.of(context).colorScheme.error : null,
              ),
            ),
          ],
        ),
        subtitle: Text(
          '${_dateTime(transaction.createdAt)} · ${isRefunded ? s.refunded : s.sale}'
          '${linkedRefund == null ? '' : ' · ${s.refund} ${SaleDisplayLabel.format(orderNo: linkedRefund!.orderNo, note: linkedRefund!.note)}'}',
        ),
        children: [
          for (final item in transaction.items)
            ListTile(
              dense: true,
              title: Text(
                item.service.trim().isEmpty
                    ? (item.productId ?? '—')
                    : MenuLocalizedText.resolve(item.service, menuLocale),
              ),
              subtitle: Text('${item.quantity.toStringAsFixed(1)} × ${LakAmountInput.formatLak(item.price)}'),
              trailing: Text(LakAmountInput.formatLak(item.total)),
            ),
          if (transaction.discountAmount > 0)
            _DetailRow(label: s.discount, value: '-${LakAmountInput.formatLak(transaction.discountAmount)}'),
          _DetailRow(label: s.payment, value: _paymentLabel(s, transaction.paymentMethod)),
          _DetailRow(label: s.full, value: transaction.orderNo),
          if (table != null) _DetailRow(label: s.currentTable, value: s.tableLabel(table)),
          if (linkedRefund?.reason != null) _DetailRow(label: s.refundReason, value: linkedRefund!.reason!),
          if (linkedRefund != null) _DetailRow(label: s.refundNo, value: linkedRefund!.orderNo),
          Padding(
            padding: const EdgeInsets.all(AppSizes.padding),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: isPrinting ? null : onPrint,
                  icon: const Icon(Icons.print_outlined),
                  label: Text(isPrinting ? s.printing : isRefunded ? s.reprintRefund : s.reprintReceipt),
                ),
                if (!isRefunded) ...[
                  const SizedBox(width: AppSizes.paddingSmall),
                  OutlinedButton.icon(
                    onPressed: isRefunding ? null : onRefund,
                    icon: const Icon(Icons.undo),
                    label: Text(s.refundOrder),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _dateTime(DateTime value) {
    final local = value.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
  }

  String _paymentLabel(dynamic s, PaymentMethod method) {
    return switch (method) {
      PaymentMethod.cash => s.cash,
      PaymentMethod.card => s.card,
      PaymentMethod.transfer => s.transfer,
    };
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      title: Text(label),
      trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.paddingSmall),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
        ),
      ),
    );
  }
}

class RefundReasonDialog {
  RefundReasonDialog._();

  static Future<String?> show(
    BuildContext context, {
    required String orderNo,
    String? note,
    required String amountText,
  }) {
    return showDialog<String>(
      context: context,
      builder: (context) => _RefundReasonDialogContent(
        orderNo: orderNo,
        note: note,
        amountText: amountText,
      ),
    );
  }
}

class _RefundReasonDialogContent extends ConsumerStatefulWidget {
  final String orderNo;
  final String? note;
  final String amountText;

  const _RefundReasonDialogContent({
    required this.orderNo,
    required this.amountText,
    this.note,
  });

  @override
  ConsumerState<_RefundReasonDialogContent> createState() => _RefundReasonDialogContentState();
}

class _RefundReasonDialogContentState extends ConsumerState<_RefundReasonDialogContent> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    return AlertDialog(
      title: Text(s.refundOrder),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.refundOrderBody,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSizes.paddingSmall),
            Text(
              s.orderNoLabel(SaleDisplayLabel.format(orderNo: widget.orderNo, note: widget.note)),
            ),
            Text(
              s.fullOrderNo(widget.orderNo),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Text(s.amountLabel(widget.amountText)),
            const SizedBox(height: AppSizes.padding),
            TextFormField(
              controller: _reasonController,
              autofocus: true,
              maxLines: 3,
              decoration: InputDecoration(labelText: s.refundReason),
              validator: (value) => (value ?? '').trim().isEmpty ? s.enterRefundReason : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.cancel)),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, _reasonController.text.trim());
            }
          },
          child: Text(s.confirmRefund),
        ),
      ],
    );
  }
}
