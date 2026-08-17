import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/menu/menu_localized_text.dart';
import '../../../../core/services/sales/lak_amount_field.dart';
import '../../../../core/services/sales/lak_amount_input.dart';
import '../../../../core/themes/app_sizes.dart';
import '../../../../domain/entities/product_entity.dart';
import '../../../providers/locale/locale_notifier.dart';

class LocalPriceEditResult {
  final double? price;
  final bool markStopped;

  const LocalPriceEditResult.custom(this.price) : markStopped = false;

  const LocalPriceEditResult.restore()
      : price = null,
        markStopped = false;

  const LocalPriceEditResult.stopSale()
      : price = null,
        markStopped = true;
}

class LocalPriceDialog {
  LocalPriceDialog._();

  static Future<LocalPriceEditResult?> show(
    BuildContext context, {
    required ProductEntity product,
  }) {
    return showDialog<LocalPriceEditResult>(
      context: context,
      builder: (context) => _LocalPriceDialogContent(product: product),
    );
  }
}

class _LocalPriceDialogContent extends ConsumerStatefulWidget {
  final ProductEntity product;

  const _LocalPriceDialogContent({required this.product});

  @override
  ConsumerState<_LocalPriceDialogContent> createState() => _LocalPriceDialogContentState();
}

class _LocalPriceDialogContentState extends ConsumerState<_LocalPriceDialogContent> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _priceController = TextEditingController(
    text: LakAmountInput.toInputText(widget.product.customPrice ?? widget.product.price),
  );

  @override
  void dispose() {
    _priceController.dispose();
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
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.googleBasePrice(LakAmountInput.formatLak(widget.product.price))),
            const SizedBox(height: AppSizes.padding),
            LakAmountField(
              controller: _priceController,
              label: s.localCustomPrice,
              autofocus: true,
              validator: (value) {
                final price = LakAmountInput.parseToLak(value);
                if (price == null) {
                  return s.enterValidPriceGte0;
                }

                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.cancel)),
        TextButton(
          onPressed: () => Navigator.pop(context, const LocalPriceEditResult.stopSale()),
          child: Text(s.stopSale),
        ),
        if (widget.product.hasCustomPrice)
          TextButton(
            onPressed: () => Navigator.pop(context, const LocalPriceEditResult.restore()),
            child: Text(s.resetToBasePrice),
          ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) {
              return;
            }

            Navigator.pop(
              context,
              LocalPriceEditResult.custom(LakAmountInput.parseToLak(_priceController.text)!),
            );
          },
          child: Text(s.saveLocalPrice),
        ),
      ],
    );
  }
}
