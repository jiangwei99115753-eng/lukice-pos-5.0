import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/services/menu/menu_localized_text.dart';
import '../../../core/services/sales/lak_amount_field.dart';
import '../../../core/services/sales/lak_amount_input.dart';
import '../../../core/themes/app_sizes.dart';
import '../../../core/utils/sale_display_label.dart';
import '../../../domain/entities/settlement_entity.dart';
import '../../providers/locale/locale_notifier.dart';
import '../../providers/settlement/settlement_notifier.dart';
import '../../widgets/app_empty_state.dart';

/// Settlement board. Opens on local sales cache; cloud icon pulls server
/// (rate-limited). Posting writes locally and queues upload.
class SettlementScreen extends ConsumerStatefulWidget {
  const SettlementScreen({super.key});

  @override
  ConsumerState<SettlementScreen> createState() => _SettlementScreenState();
}

class _SettlementScreenState extends ConsumerState<SettlementScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
        () => ref.read(settlementNotifierProvider.notifier).load());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(settlementNotifierProvider);
    final notifier = ref.read(settlementNotifierProvider.notifier);
    final s = ref.watch(appStringsProvider);
    final menuLocale = ref.watch(menuLocaleProvider);
    final busy = state.isLoading || state.isRefreshing;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.settlementTitle),
        actions: [
          TextButton(
            onPressed: busy || state.items.isEmpty
                ? null
                : notifier.selectAll,
            child: Text(s.all),
          ),
          TextButton(
            onPressed:
                state.selectedIds.isEmpty ? null : notifier.clearSelection,
            child: Text(s.clear),
          ),
          IconButton(
            tooltip: s.supplierProducts,
            onPressed: busy
                ? null
                : () async {
                    await context.push(AppRoutes.settlementProducts);
                    await notifier.load();
                  },
            icon: const Icon(Icons.inventory_2_outlined),
          ),
          IconButton(
            tooltip: s.refresh,
            onPressed: busy ? null : () => notifier.refreshFromServer(),
            icon: state.isRefreshing
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.cloud_download_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          if (state.fromServer)
            Material(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.cloud_done_outlined, size: 20),
                title: Text(s.settlementFromServerHint),
              ),
            ),
          if (state.errorMessage != null)
            ColoredBox(
              color: Theme.of(context).colorScheme.errorContainer,
              child: ListTile(
                dense: true,
                title: Text(state.errorMessage!),
                trailing: TextButton(
                  onPressed: busy ? null : () => notifier.refreshFromServer(),
                  child: Text(s.retry),
                ),
              ),
            ),
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : state.items.isEmpty
                    ? AppEmptyState(
                        icon: Icons.handshake_outlined,
                        title: s.noOpenSettlements,
                        message: s.noOpenSettlementsHint,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppSizes.padding),
                        itemCount: state.items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = state.items[index];
                          final selected = state.selectedIds.contains(item.id);
                          final unit =
                              state.unitCosts[item.id] ?? item.defaultCost;
                          final day = item.soldAt.length >= 10
                              ? item.soldAt.substring(0, 10)
                              : item.soldAt;
                          return Card(
                            child: CheckboxListTile(
                              value: selected,
                              onChanged: (_) => notifier.toggle(item.id),
                              title: Text(MenuLocalizedText.resolve(
                                  item.productName, menuLocale)),
                              subtitle: Text(
                                [
                                  if (item.supplierName.isNotEmpty)
                                    item.supplierName,
                                  '$day  #${SaleDisplayLabel.format(orderNo: item.orderNo, note: item.saleNote)}',
                                  s.qtyTimesPrice(item.remainQty, LakAmountInput.formatLak(unit)),
                                ].join('\n'),
                              ),
                              secondary: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: s.editCost,
                                    icon: const Icon(Icons.edit),
                                    onPressed: () async {
                                      final edited =
                                          await _editCostDialog(context, unit);
                                      if (edited != null) {
                                        notifier.setUnitCost(item.id, edited);
                                      }
                                    },
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: s.doesNotNeedSettlement,
                                    icon: const Icon(Icons.block),
                                    onPressed: () => _markNoSettlement(
                                      context,
                                      notifier,
                                      item,
                                    ),
                                  ),
                                ],
                              ),
                              isThreeLine: true,
                            ),
                          );
                        },
                      ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.padding),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.selectedSummary(state.selectedIds.length, LakAmountInput.formatLak(state.selectedTotal)),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  FilledButton(
                    onPressed: state.isSaving || state.selectedIds.isEmpty
                        ? null
                        : () async {
                            final items = state.items
                                .where((item) =>
                                    state.selectedIds.contains(item.id))
                                .toList(growable: false);
                            final prices =
                                await showDialog<Map<String, double>>(
                              context: context,
                              builder: (context) => _SettlementPriceDialog(
                                items: items,
                                initialPrices: state.unitCosts,
                              ),
                            );
                            if (prices == null || !context.mounted) {
                              return;
                            }
                            notifier.setUnitCosts(prices);
                            // No toast: it covers the Settle button. The list
                            // reloading without the item is the confirmation.
                            await notifier.confirmSelected(
                                paymentMethod: 'Cash');
                          },
                    child: state.isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(s.settle),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<double?> _editCostDialog(BuildContext context, double current) async {
    final s = ref.read(appStringsProvider);
    final controller =
        TextEditingController(text: LakAmountInput.toInputText(current));
    return showDialog<double>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(s.settlementUnitCost),
          content: LakAmountField(
            controller: controller,
            label: s.costLak,
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(s.cancel)),
            FilledButton(
              onPressed: () {
                final parsed = LakAmountInput.parseToLak(controller.text);
                Navigator.pop(context, parsed);
              },
              child: Text(s.ok),
            ),
          ],
        );
      },
    );
  }

  Future<void> _markNoSettlement(
    BuildContext context,
    SettlementNotifier notifier,
    OpenSettlementItemEntity item,
  ) async {
    final s = ref.read(appStringsProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.noSettlementRequiredTitle),
        content: Text(s.noSettlementRequiredBody(
            MenuLocalizedText.resolve(item.productName, ref.read(menuLocaleProvider)))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.noSettlement),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    await notifier.markNoSettlement(item);
  }
}

class _SettlementPriceDialog extends ConsumerStatefulWidget {
  final List<OpenSettlementItemEntity> items;
  final Map<String, double> initialPrices;

  const _SettlementPriceDialog({
    required this.items,
    required this.initialPrices,
  });

  @override
  ConsumerState<_SettlementPriceDialog> createState() => _SettlementPriceDialogState();
}

class _SettlementPriceDialogState extends ConsumerState<_SettlementPriceDialog> {
  late final Map<String, TextEditingController> _controllers = {
    for (final item in widget.items)
      item.id: TextEditingController(
        text: LakAmountInput.toInputText(
          widget.initialPrices[item.id] ?? item.defaultCost,
        ),
      ),
  };
  String? _error;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  double get _total {
    var total = 0.0;
    for (final item in widget.items) {
      final unit = LakAmountInput.parseToLak(_controllers[item.id]?.text) ?? 0;
      total += item.remainQty * unit;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final menuLocale = ref.watch(menuLocaleProvider);
    return AlertDialog(
      title: Text(s.confirmSettlementPrices),
      content: SizedBox(
        width: 560,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.confirmSettlementPricesBody),
            const SizedBox(height: AppSizes.padding),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: widget.items.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSizes.paddingSmall),
                itemBuilder: (context, index) {
                  final item = widget.items[index];
                  final hasNoDefault = item.defaultCost <= 0;
                  return Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSizes.paddingSmall),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            MenuLocalizedText.resolve(item.productName, menuLocale),
                              style: Theme.of(context).textTheme.titleSmall),
                          Text(
                            [
                              if (item.supplierName.isNotEmpty)
                                item.supplierName,
                              s.qtyLabel(item.remainQty),
                              if (hasNoDefault) s.noDefaultCostRequired,
                            ].join(' · '),
                          ),
                          const SizedBox(height: AppSizes.paddingSmall),
                          LakAmountField(
                            controller: _controllers[item.id]!,
                            label: s.settlementUnitPrice,
                            onChanged: (_) => setState(() => _error = null),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSizes.padding),
            Text(
              s.totalAmount(LakAmountInput.formatLak(_total)),
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSizes.paddingSmall),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: _confirm,
          child: Text(s.confirmSettlement),
        ),
      ],
    );
  }

  void _confirm() {
    final prices = <String, double>{};
    final menuLocale = ref.read(menuLocaleProvider);
    for (final item in widget.items) {
      final price = LakAmountInput.parseToLak(_controllers[item.id]?.text);
      if (price == null || price <= 0) {
        setState(() {
          _error = ref.read(appStringsProvider).enterPriceGt0(
                MenuLocalizedText.resolve(item.productName, menuLocale),
              );
        });
        return;
      }
      prices[item.id] = price;
    }
    Navigator.pop(context, prices);
  }
}
