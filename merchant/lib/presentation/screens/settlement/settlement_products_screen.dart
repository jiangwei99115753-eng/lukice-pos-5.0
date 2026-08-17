import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/menu/menu_localized_text.dart';
import '../../../core/services/sales/lak_amount_field.dart';
import '../../../core/services/sales/lak_amount_input.dart';
import '../../../core/themes/app_sizes.dart';
import '../../../domain/entities/product_entity.dart';
import '../../providers/locale/locale_notifier.dart';
import '../../providers/settlement/settlement_products_notifier.dart';
import '../../widgets/app_empty_state.dart';

/// Flags which products are bought from a supplier, without editing the Menu
/// sheet. Sales of a flagged product create a settlement obligation.
class SettlementProductsScreen extends ConsumerWidget {
  const SettlementProductsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final menuLocale = ref.watch(menuLocaleProvider);
    final state = ref.watch(settlementProductsNotifierProvider);
    final notifier = ref.read(settlementProductsNotifierProvider.notifier);
    final products = state.visibleProducts;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.supplierProducts),
        actions: [
          IconButton(
            onPressed: state.isLoading ? null : notifier.load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          if (state.errorMessage != null)
            ColoredBox(
              color: Theme.of(context).colorScheme.errorContainer,
              child: ListTile(dense: true, title: Text(state.errorMessage!)),
            ),
          Padding(
            padding: const EdgeInsets.all(AppSizes.padding),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                labelText: s.searchProduct,
              ),
              onChanged: notifier.search,
            ),
          ),
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : products.isEmpty
                    ? AppEmptyState(
                        icon: Icons.inventory_2_outlined,
                        title: s.noProducts,
                        message: s.noProductsSettlementHint,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSizes.padding),
                        itemCount: products.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final product = products[index];
                          final sourceLabel = product.settlementSource == 'auto'
                              ? s.autoRule
                              : s.manual;
                          return Card(
                            child: ListTile(
                              title: Text(MenuLocalizedText.resolve(product.name, menuLocale)),
                              subtitle: Text(
                                product.requiresSettlement
                                    ? '[$sourceLabel] ${s.settlementTag} · '
                                        '${product.supplierName?.isNotEmpty == true ? product.supplierName : s.noSupplier} · '
                                        '${s.costPrefix(LakAmountInput.formatLak(product.supplierCost ?? 0))}'
                                    : '[$sourceLabel] ${s.noSettlementTag}',
                              ),
                              trailing: product.requiresSettlement
                                  ? Icon(
                                      Icons.handshake,
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                    )
                                  : OutlinedButton.icon(
                                      onPressed: () async {
                                        final ok = await notifier.save(
                                          productId: product.id,
                                          requiresSettlement: true,
                                          supplierName:
                                              product.supplierName ?? '',
                                          supplierCost:
                                              product.supplierCost ?? 0,
                                        );
                                        if (ok && context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                s.restoredToSettlement(
                                                  MenuLocalizedText.resolve(
                                                    product.name,
                                                    menuLocale,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          );
                                        }
                                      },
                                      icon: const Icon(Icons.restore, size: 18),
                                      label: Text(s.restore),
                                    ),
                              onTap: () => _edit(context, ref, product),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Future<void> _edit(
      BuildContext context, WidgetRef ref, ProductEntity product) async {
    final s = ref.read(appStringsProvider);
    final menuLocale = ref.read(menuLocaleProvider);
    final displayName = MenuLocalizedText.resolve(product.name, menuLocale);
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _EditDialog(product: product),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.savedProductName(displayName))),
      );
    }
  }
}

class _EditDialog extends ConsumerStatefulWidget {
  final ProductEntity product;

  const _EditDialog({required this.product});

  @override
  ConsumerState<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends ConsumerState<_EditDialog> {
  late bool _requiresSettlement = widget.product.requiresSettlement;
  late final TextEditingController _supplier =
      TextEditingController(text: widget.product.supplierName ?? '');
  late final TextEditingController _cost = TextEditingController(
      text: LakAmountInput.toInputText(widget.product.supplierCost ?? 0));
  bool _isSaving = false;

  @override
  void dispose() {
    _supplier.dispose();
    _cost.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final displayName = MenuLocalizedText.resolve(
      widget.product.name,
      ref.watch(menuLocaleProvider),
    );

    return AlertDialog(
      title: Text(displayName),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.needsSettlement),
            value: _requiresSettlement,
            onChanged: (value) => setState(() => _requiresSettlement = value),
          ),
          TextField(
            controller: _supplier,
            enabled: _requiresSettlement,
            decoration: InputDecoration(labelText: s.supplier),
          ),
          const SizedBox(height: AppSizes.paddingSmall),
          LakAmountField(
            controller: _cost,
            label: s.defaultCostLak,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : Text(s.save),
        ),
      ],
    );
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final ok = await ref.read(settlementProductsNotifierProvider.notifier).save(
          productId: widget.product.id,
          requiresSettlement: _requiresSettlement,
          supplierName: _supplier.text.trim(),
          supplierCost: LakAmountInput.parseToLak(_cost.text) ?? 0,
        );
    if (!mounted) {
      return;
    }
    setState(() => _isSaving = false);
    Navigator.pop(context, ok);
  }
}
