import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'lak_amount_input.dart';

/// Short Kip entry: type `15`, see `,000` and full `₭15,000` so cashiers do not misread.
class LakAmountField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final bool autofocus;

  const LakAmountField({
    super.key,
    required this.controller,
    required this.label,
    this.validator,
    this.onChanged,
    this.autofocus = false,
  });

  @override
  State<LakAmountField> createState() => _LakAmountFieldState();
}

class _LakAmountFieldState extends State<LakAmountField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant LakAmountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTextChanged);
      widget.controller.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final lak = LakAmountInput.parseToLak(widget.controller.text);
    final preview = lak == null ? '—' : LakAmountInput.formatLak(lak);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: widget.controller,
          autofocus: widget.autofocus,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          ],
          onChanged: widget.onChanged,
          decoration: InputDecoration(
            labelText: widget.label,
            helperText: 'Type short number; ,000 is added automatically',
            suffixText: ',000',
            suffixStyle: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.primary,
                ),
          ),
          validator: widget.validator,
        ),
        const SizedBox(height: 6),
        Text(
          '= $preview',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
      ],
    );
  }
}
