import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

/// Read-only YYYY-MM-DD field that opens a calendar picker.
class DateField extends StatefulWidget {
  const DateField({
    super.key,
    required this.controller,
    required this.label,
    this.onChanged,
    this.enabled = true,
    this.locale = 'zh',
  });

  final TextEditingController controller;
  final String label;
  final VoidCallback? onChanged;
  final bool enabled;
  final String locale;

  @override
  State<DateField> createState() => _DateFieldState();
}

class _DateFieldState extends State<DateField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_tick);
  }

  @override
  void didUpdateWidget(covariant DateField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_tick);
      widget.controller.addListener(_tick);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_tick);
    super.dispose();
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  Future<void> _pick() async {
    if (!widget.enabled) return;
    final parsed = DateTime.tryParse(widget.controller.text.trim());
    final now = DateTime.now();
    final initial = parsed ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 3),
      locale: Locale(L10n.materialLocale(widget.locale)),
    );
    if (picked == null) return;
    final m = picked.month.toString().padLeft(2, '0');
    final d = picked.day.toString().padLeft(2, '0');
    widget.controller.text = '${picked.year}-$m-$d';
    widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final empty = widget.controller.text.trim().isEmpty;
    return TextField(
      controller: widget.controller,
      readOnly: true,
      enabled: widget.enabled,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: 'YYYY-MM-DD',
        border: const OutlineInputBorder(),
        isDense: true,
        suffixIcon: IconButton(
          icon: Icon(empty ? Icons.calendar_today_outlined : Icons.clear, size: 18),
          onPressed: !widget.enabled
              ? null
              : () {
                  if (!empty) {
                    widget.controller.clear();
                    widget.onChanged?.call();
                  } else {
                    _pick();
                  }
                },
        ),
      ),
      onTap: _pick,
    );
  }
}
