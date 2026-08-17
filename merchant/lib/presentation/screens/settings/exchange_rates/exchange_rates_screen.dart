import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/services/exchange/exchange_rate_service.dart';
import '../../../../core/services/exchange/fx_currency.dart';
import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_sizes.dart';
import '../../../../domain/entities/fx_exchange_entity.dart';
import '../../../providers/exchange_rates/exchange_rates_notifier.dart';
import '../../../providers/exchange_rates/fx_access.dart';
import '../../../providers/locale/locale_notifier.dart';

/// Teller-style FX deal desk: Buy/Sell → amounts → confirm → recent + rates board.
class ExchangeRatesScreen extends ConsumerStatefulWidget {
  const ExchangeRatesScreen({super.key});

  @override
  ConsumerState<ExchangeRatesScreen> createState() => _ExchangeRatesScreenState();
}

class _ExchangeRatesScreenState extends ConsumerState<ExchangeRatesScreen> {
  late final TextEditingController _amountController;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(text: '1');
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final isAuthorized = ref.watch(canAccessExchangeProvider);

    if (!isAuthorized) {
      return Scaffold(
        appBar: AppBar(title: Text(s.exchangeRates)),
        body: Center(child: Text(s.cannotUseExchangeRates)),
      );
    }

    final state = ref.watch(exchangeRatesNotifierProvider);
    final notifier = ref.read(exchangeRatesNotifierProvider.notifier);
    final theme = Theme.of(context);

    ref.listen<String>(
      exchangeRatesNotifierProvider.select((s) => s.amountText),
      (prev, next) {
        if (_amountController.text == next) return;
        _amountController.value = TextEditingValue(
          text: next,
          selection: TextSelection.collapsed(offset: next.length),
        );
      },
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(s.exchangeRates),
        actions: [
          IconButton(
            tooltip: s.fxRefreshGoogle,
            onPressed: state.loading ? null : () => notifier.refreshGoogle(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.loading) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.padding,
                AppSizes.padding,
                AppSizes.padding,
                AppSizes.padding,
              ),
              children: [
                _TellerDealPanel(
                  amountController: _amountController,
                  state: state,
                  notifier: notifier,
                  strings: s,
                  formatAmount: _fmt,
                  onConfirm: () => _confirmAndRecord(s),
                ),
                if (state.error != null) ...[
                  const SizedBox(height: AppSizes.paddingSmall),
                  Text(state.error!, style: TextStyle(color: theme.colorScheme.error)),
                ],
                if (state.statusMessage != null) ...[
                  const SizedBox(height: AppSizes.paddingSmall),
                  Text(state.statusMessage!, style: theme.textTheme.bodySmall),
                ],
                const SizedBox(height: AppSizes.padding),
                Text(s.fxRecentTitle, style: theme.textTheme.titleSmall),
                const SizedBox(height: AppSizes.paddingSmall),
                _RecentList(recent: state.recent, format: _fmt),
                const SizedBox(height: AppSizes.padding),
                Theme(
                  data: theme.copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    initiallyExpanded: true,
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(bottom: AppSizes.paddingSmall),
                    title: Text(s.fxBoardTitle, style: theme.textTheme.titleSmall),
                    children: [
                      _RatesBoard(
                        board: state.board,
                        selected: state.foreignCurrency,
                        strings: s,
                        formatRate: _fmt,
                        onSelect: notifier.setForeignCurrency,
                        onEdit: (entry) => _editManual(entry),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _fmt(double value) {
    if (value >= 100) {
      return value.toStringAsFixed(0).replaceAllMapped(
            RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
            (m) => '${m[1]},',
          );
    }
    if (value >= 1) return value.toStringAsFixed(2);
    return value.toStringAsFixed(4);
  }

  /// 营业日日历选择（本页 UI 已隐藏；以后其他入口可直接调用）。
  // ignore: unused_element
  Future<void> _pickBusinessDate() async {
    final state = ref.read(exchangeRatesNotifierProvider);
    final notifier = ref.read(exchangeRatesNotifierProvider.notifier);
    final parts = state.businessDate.split('-');
    final initial = parts.length == 3
        ? DateTime(
            int.parse(parts[0]),
            int.parse(parts[1]),
            int.parse(parts[2]),
          )
        : DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      await notifier.setBusinessDate(picked);
    }
  }

  Future<void> _confirmAndRecord(AppStrings s) async {
    final state = ref.read(exchangeRatesNotifierProvider);
    if (!state.canConfirm) return;

    final received =
        '${_fmt(state.receivedAmount!)} ${state.receivedCurrency.symbol} ${state.receivedCurrency.code}';
    final paid =
        '${_fmt(state.paidAmount!)} ${state.paidCurrency.symbol} ${state.paidCurrency.code}';
    final sideLabel = state.dealSide == FxDealSide.buy ? s.fxBuy : s.fxSell;
    final rateLine = state.rateToLak == null
        ? null
        : '$sideLabel · ${s.fxAppliedRate}: 1 ${state.foreignCurrency.code} = ${_fmt(state.rateToLak!)} ₭';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.fxConfirmExchange),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.fxConfirmExchangeBody),
            const SizedBox(height: 12),
            Text('${s.fxReceived}: $received'),
            Text('${s.fxPaid}: $paid'),
            if (rateLine != null) ...[
              const SizedBox(height: 8),
              Text(rateLine, style: Theme.of(ctx).textTheme.bodySmall),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.confirm)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await ref.read(exchangeRatesNotifierProvider.notifier).recordCurrentExchange();
  }

  Future<void> _editManual(FxBoardEntry entry) async {
    final s = ref.read(appStringsProvider);
    final currency = entry.currency;
    final google = entry.googleRateToLak;
    String seed(double? v) =>
        v == null ? '' : v.toStringAsFixed(v >= 1 ? 2 : 6);
    // Default fields: applied (manual/deal) else Google.
    final buySeed = entry.buyRateToLak ?? entry.rateToLak ?? google;
    final sellSeed = entry.sellRateToLak ?? entry.rateToLak ?? google;
    final buyController = TextEditingController(text: seed(buySeed));
    final sellController = TextEditingController(text: seed(sellSeed ?? buySeed));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${s.fxEditManual} · ${currency.symbol} ${currency.code}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (google != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${s.fxGoogleRate}: ${_fmt(google)}',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
              ),
            if (google != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () {
                    buyController.text = seed(google);
                    sellController.text = seed(google);
                  },
                  icon: const Icon(Icons.restore, size: 18),
                  label: Text(s.fxUseGoogle),
                ),
              ),
            ],
            TextField(
              controller: buyController,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: s.fxBuyRateToLak,
                hintText: '1 ${currency.code} = ? ₭',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: sellController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: s.fxSellRateToLak,
                hintText: '1 ${currency.code} = ? ₭',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.save)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final buy = double.tryParse(buyController.text.replaceAll(',', '').trim());
    final sell = double.tryParse(sellController.text.replaceAll(',', '').trim());
    if (buy == null || buy <= 0 || sell == null || sell <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.fxInvalidBuySell)));
      return;
    }
    await ref.read(exchangeRatesNotifierProvider.notifier).saveManual(
          currency: currency,
          buyRateToLak: buy,
          sellRateToLak: sell,
        );
  }
}

class _TellerDealPanel extends StatelessWidget {
  const _TellerDealPanel({
    required this.amountController,
    required this.state,
    required this.notifier,
    required this.strings,
    required this.formatAmount,
    required this.onConfirm,
  });

  final TextEditingController amountController;
  final ExchangeRatesState state;
  final ExchangeRatesNotifier notifier;
  final AppStrings strings;
  final String Function(double) formatAmount;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AppSizes.radius),
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSizes.radius),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<FxDealSide>(
                segments: [
                  ButtonSegment(value: FxDealSide.buy, label: Text(strings.fxBuy)),
                  ButtonSegment(value: FxDealSide.sell, label: Text(strings.fxSell)),
                ],
                selected: {state.dealSide},
                onSelectionChanged: (set) {
                  if (set.isNotEmpty) notifier.setDealSide(set.first);
                },
              ),
              const SizedBox(height: AppSizes.padding),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in FxCurrency.quoted)
                    ChoiceChip(
                      label: Text('${c.symbol} ${c.code}'),
                      selected: state.foreignCurrency == c,
                      onSelected: (_) => notifier.setForeignCurrency(c),
                    ),
                ],
              ),
              const SizedBox(height: AppSizes.padding),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(value: true, label: Text(strings.fxAmountInForeign)),
                  ButtonSegment(value: false, label: Text(strings.fxAmountInLak)),
                ],
                selected: {state.amountInForeign},
                onSelectionChanged: (set) {
                  if (set.isNotEmpty) notifier.setAmountInForeign(set.first);
                },
              ),
              const SizedBox(height: AppSizes.paddingSmall),
              TextField(
                controller: amountController,
                decoration: InputDecoration(
                  labelText: strings.fxAmount,
                  suffixText: state.amountInForeign
                      ? state.foreignCurrency.code
                      : FxCurrency.lak.code,
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                onChanged: notifier.setAmountText,
              ),
              const SizedBox(height: AppSizes.padding),
              Row(
                children: [
                  Expanded(
                    child: _AmountBlock(
                      label: strings.fxReceived,
                      amount: state.receivedAmount,
                      currency: state.receivedCurrency,
                      formatAmount: formatAmount,
                      emphasize: true,
                    ),
                  ),
                  const SizedBox(width: AppSizes.paddingSmall),
                  Expanded(
                    child: _AmountBlock(
                      label: strings.fxPaid,
                      amount: state.paidAmount,
                      currency: state.paidCurrency,
                      formatAmount: formatAmount,
                      emphasize: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.paddingSmall),
              Text(
                state.rateToLak == null
                    ? '${strings.fxAppliedRate}: ${strings.fxNoRate}'
                    : '${state.dealSide == FxDealSide.buy ? strings.fxBuy : strings.fxSell}'
                        ' · ${strings.fxAppliedRate}: 1 ${state.foreignCurrency.code} = '
                        '${formatAmount(state.rateToLak!)} ₭',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSizes.padding),
              FilledButton(
                onPressed: state.loading || !state.canConfirm ? null : onConfirm,
                child: Text(strings.fxConfirmExchange),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AmountBlock extends StatelessWidget {
  const _AmountBlock({
    required this.label,
    required this.amount,
    required this.currency,
    required this.formatAmount,
    this.emphasize = false,
  });

  final String label;
  final double? amount;
  final FxCurrency currency;
  final String Function(double) formatAmount;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            amount == null ? '0.00' : formatAmount(amount!),
            style: (emphasize ? theme.textTheme.headlineSmall : theme.textTheme.titleLarge)
                ?.copyWith(
              fontWeight: FontWeight.w800,
              color: amount == null ? theme.colorScheme.outline : theme.colorScheme.onSurface,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            '${currency.symbol} ${currency.code}',
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _RecentList extends StatelessWidget {
  const _RecentList({
    required this.recent,
    required this.format,
  });

  final List<FxExchangeEntity> recent;
  final String Function(double) format;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (recent.isEmpty) {
      return const SizedBox.shrink();
    }
    final preview = recent.take(8).toList(growable: false);
    return Column(
      children: [
        for (final row in preview)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${format(row.fromAmount)} ${row.fromCurrency} → ${format(row.toAmount)} ${row.toCurrency}',
                    style: theme.textTheme.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  _time(row.createdAt),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  String _time(DateTime value) {
    final local = value.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(local.hour)}:${two(local.minute)}';
  }
}

class _RatesBoard extends StatelessWidget {
  const _RatesBoard({
    required this.board,
    required this.selected,
    required this.strings,
    required this.formatRate,
    required this.onSelect,
    required this.onEdit,
  });

  final List<FxBoardEntry> board;
  final FxCurrency selected;
  final AppStrings strings;
  final String Function(double) formatRate;
  final ValueChanged<FxCurrency> onSelect;
  final ValueChanged<FxBoardEntry> onEdit;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 4
            : constraints.maxWidth >= 600
                ? 3
                : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: AppSizes.paddingSmall,
            crossAxisSpacing: AppSizes.paddingSmall,
            childAspectRatio: 0.88,
          ),
          itemCount: board.length,
          itemBuilder: (context, index) {
            final entry = board[index];
            return _CurrencyTile(
              entry: entry,
              selected: entry.currency == selected,
              strings: strings,
              onTap: () => onSelect(entry.currency),
              onLongPress: () => onEdit(entry),
              onEdit: () => onEdit(entry),
              formatRate: formatRate,
            );
          },
        );
      },
    );
  }
}

class _CurrencyTile extends StatelessWidget {
  const _CurrencyTile({
    required this.entry,
    required this.selected,
    required this.strings,
    required this.onTap,
    required this.onLongPress,
    required this.onEdit,
    required this.formatRate,
  });

  final FxBoardEntry entry;
  final bool selected;
  final AppStrings strings;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onEdit;
  final String Function(double) formatRate;

  String _appliedLabel() {
    switch (entry.appliedSource) {
      case FxAppliedSource.manual:
        return strings.fxSourceManual;
      case FxAppliedSource.deal:
        return strings.fxSourceDeal;
      case FxAppliedSource.google:
        return strings.fxSourceGoogle;
      case null:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final google = entry.googleRateToLak;
    final applied = entry.rateToLak ?? entry.buyRateToLak;

    return Material(
      color: selected ? AppColors.brand.withValues(alpha: 0.08) : theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AppSizes.radius),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(AppSizes.radius),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radius),
            border: Border.all(
              color: selected ? AppColors.brand : theme.colorScheme.outlineVariant,
              width: selected ? 1.5 : 0.8,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      entry.currency.symbol,
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: strings.fxEditManual,
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                    ),
                  ],
                ),
                Text(
                  entry.currency.code,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                Text(
                  google == null
                      ? '${strings.fxGoogleRate}: —'
                      : '${strings.fxGoogleRate}: ${formatRate(google)}',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  applied == null
                      ? '${strings.fxSourceApplied}: —'
                      : '${strings.fxSourceApplied}: ${formatRate(applied)}',
                  style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  _appliedLabel(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
