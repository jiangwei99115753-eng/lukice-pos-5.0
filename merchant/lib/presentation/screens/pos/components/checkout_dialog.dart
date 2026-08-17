import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/sales/lak_amount_field.dart';
import '../../../../core/services/sales/lak_amount_input.dart';
import '../../../../core/services/sales/sale_pricing_service.dart';
import '../../../../core/themes/app_sizes.dart';
import '../../../../domain/entities/sale_entity.dart';
import '../../../providers/locale/locale_notifier.dart';

class CheckoutRequest {
  final DiscountType discountType;
  final double discountValue;
  final PaymentMethod paymentMethod;
  final double receivedAmount;
  final String? vipNumber;
  final String? note;

  const CheckoutRequest({
    required this.discountType,
    required this.discountValue,
    required this.paymentMethod,
    required this.receivedAmount,
    this.vipNumber,
    this.note,
  });
}

class CheckoutDialog {
  CheckoutDialog._();

  static Future<CheckoutRequest?> show(
    BuildContext context, {
    required double subtotal,
  }) {
    return showDialog<CheckoutRequest>(
      context: context,
      builder: (context) => _CheckoutDialogContent(subtotal: subtotal),
    );
  }
}

class _CheckoutDialogContent extends ConsumerStatefulWidget {
  final double subtotal;

  const _CheckoutDialogContent({
    required this.subtotal,
  });

  @override
  ConsumerState<_CheckoutDialogContent> createState() => _CheckoutDialogContentState();
}

class _CheckoutDialogContentState extends ConsumerState<_CheckoutDialogContent> {
  final _formKey = GlobalKey<FormState>();
  final _discountController = TextEditingController(text: '0');
  final _receivedController = TextEditingController();
  final _noteController = TextEditingController();

  DiscountType _discountType = DiscountType.none;
  PaymentMethod _paymentMethod = PaymentMethod.cash;

  bool get _discountUsesLakScale =>
      _discountType == DiscountType.fixedAmount || _discountType == DiscountType.finalAmount;

  double get _discountValue {
    if (_discountType == DiscountType.percentage) {
      return double.tryParse(_discountController.text.trim()) ?? 0;
    }

    return LakAmountInput.parseToLak(_discountController.text) ?? 0;
  }

  double get _total {
    return SalePricingService.total(
      subtotal: widget.subtotal,
      type: _discountType,
      value: _discountValue,
    );
  }

  void _syncReceivedFromTotal() {
    if (_paymentMethod == PaymentMethod.cash) {
      _receivedController.text = LakAmountInput.toInputText(_total);
    }
  }

  @override
  void initState() {
    super.initState();
    _receivedController.text = LakAmountInput.toInputText(widget.subtotal);
  }

  @override
  void dispose() {
    _discountController.dispose();
    _receivedController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final discountAmount = SalePricingService.discountAmount(
      subtotal: widget.subtotal,
      type: _discountType,
      value: _discountValue,
    );

    return AlertDialog(
      title: Text(s.checkout),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _AmountRow(label: s.subtotal, value: widget.subtotal),
                const SizedBox(height: AppSizes.padding),
                DropdownButtonFormField<DiscountType>(
                  value: _discountType,
                  decoration: InputDecoration(labelText: s.discount),
                  items: const [
                    DiscountType.none,
                    DiscountType.finalAmount,
                    DiscountType.percentage,
                    DiscountType.fixedAmount,
                  ]
                      .map(
                        (type) => DropdownMenuItem(
                          value: type,
                          child: Text(_discountLabel(s, type)),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (type) {
                    if (type == null) {
                      return;
                    }

                    setState(() {
                      _discountType = type;
                      if (type == DiscountType.none) {
                        _discountController.text = '0';
                      } else if (type == DiscountType.finalAmount) {
                        _discountController.text = LakAmountInput.toInputText(widget.subtotal);
                      } else if (type == DiscountType.fixedAmount) {
                        _discountController.text = '0';
                      } else if (type == DiscountType.percentage) {
                        _discountController.text = '0';
                      }
                      _syncReceivedFromTotal();
                    });
                  },
                ),
                if (_discountType != DiscountType.none) ...[
                  const SizedBox(height: AppSizes.padding),
                  if (_discountUsesLakScale)
                    LakAmountField(
                      controller: _discountController,
                      label: _discountValueLabel(s, _discountType),
                      onChanged: (_) => setState(_syncReceivedFromTotal),
                      validator: _validateDiscount,
                    )
                  else
                    TextFormField(
                      controller: _discountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) {
                        setState(_syncReceivedFromTotal);
                      },
                      decoration: InputDecoration(
                        labelText: _discountValueLabel(s, _discountType),
                      ),
                      validator: _validateDiscount,
                    ),
                ],
                const SizedBox(height: AppSizes.padding),
                DropdownButtonFormField<PaymentMethod>(
                  value: _paymentMethod,
                  decoration: InputDecoration(labelText: s.payment),
                  items: PaymentMethod.values
                      .map(
                        (method) => DropdownMenuItem(
                          value: method,
                          child: Text(_paymentLabel(s, method)),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (method) {
                    if (method == null) {
                      return;
                    }

                    setState(() {
                      _paymentMethod = method;
                      _syncReceivedFromTotal();
                    });
                  },
                ),
                if (_paymentMethod == PaymentMethod.cash) ...[
                  const SizedBox(height: AppSizes.padding),
                  LakAmountField(
                    controller: _receivedController,
                    label: s.receivedAmount,
                    onChanged: (_) => setState(() {}),
                    validator: (value) {
                      final received = LakAmountInput.parseToLak(value);
                      if (received == null || received < _total) {
                        return s.receivedLessThanTotal;
                      }

                      return null;
                    },
                  ),
                ],
                const SizedBox(height: AppSizes.padding),
                TextFormField(
                  controller: _noteController,
                  decoration: InputDecoration(labelText: s.noteOptional),
                  maxLines: 2,
                ),
                const Divider(height: AppSizes.paddingLarge),
                _AmountRow(label: s.discount, value: discountAmount),
                const SizedBox(height: AppSizes.paddingSmall),
                _AmountRow(label: s.total, value: _total, emphasized: true),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.cancel)),
        FilledButton(
          onPressed: _submit,
          child: Text(s.complete),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final received = _paymentMethod == PaymentMethod.cash
        ? (LakAmountInput.parseToLak(_receivedController.text) ?? _total)
        : _total;

    Navigator.pop(
      context,
      CheckoutRequest(
        discountType: _discountType,
        discountValue: _discountValue,
        paymentMethod: _paymentMethod,
        receivedAmount: received,
        note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
      ),
    );
  }

  String? _validateDiscount(String? value) {
    final s = ref.read(appStringsProvider);
    if (_discountType == DiscountType.percentage) {
      final discountValue = double.tryParse(value?.trim() ?? '');
      if (discountValue == null || !discountValue.isFinite || discountValue < 0) {
        return s.enterValidNumber;
      }
      if (discountValue > 100) {
        return s.percentageExceed100;
      }
      return null;
    }

    final lak = LakAmountInput.parseToLak(value);
    if (lak == null) {
      return s.enterValidNumber;
    }
    if (_discountType == DiscountType.finalAmount && lak > widget.subtotal) {
      return s.finalAmountExceedSubtotal;
    }

    return null;
  }

  String _discountLabel(dynamic s, DiscountType type) {
    return switch (type) {
      DiscountType.none => s.noDiscount,
      DiscountType.vip => s.vipDiscount,
      DiscountType.fixedAmount => s.fixedAmount,
      DiscountType.percentage => s.discountPercent,
      DiscountType.finalAmount => s.payAmountFinal,
    };
  }

  String _discountValueLabel(dynamic s, DiscountType type) {
    return switch (type) {
      DiscountType.fixedAmount => s.discountAmount,
      DiscountType.percentage => s.discountPercent,
      DiscountType.finalAmount => s.payAmountFinal,
      _ => s.valueLabel,
    };
  }

  String _paymentLabel(dynamic s, PaymentMethod method) {
    return switch (method) {
      PaymentMethod.cash => s.cash,
      PaymentMethod.card => s.card,
      PaymentMethod.transfer => s.transfer,
    };
  }
}

class _AmountRow extends StatelessWidget {
  final String label;
  final double value;
  final bool emphasized;

  const _AmountRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = emphasized
        ? Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)
        : Theme.of(context).textTheme.bodyLarge;

    return Row(
      children: [
        Text(label, style: style),
        const Spacer(),
        Text(LakAmountInput.formatLak(value), style: style),
      ],
    );
  }
}
