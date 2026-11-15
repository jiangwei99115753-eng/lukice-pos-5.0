import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/themes/app_sizes.dart';
import '../../../../domain/entities/technician_entity.dart';
import '../../../providers/locale/locale_notifier.dart';
import '../../../providers/technician/technician_notifier.dart';

class TechnicianFormDialog extends ConsumerStatefulWidget {
  final TechnicianEntity? technician;

  const TechnicianFormDialog({super.key, this.technician});

  static Future<bool?> show(BuildContext context, {TechnicianEntity? technician}) {
    return showDialog<bool>(
      context: context,
      builder: (_) => TechnicianFormDialog(technician: technician),
    );
  }

  @override
  ConsumerState<TechnicianFormDialog> createState() => _TechnicianFormDialogState();
}

class _TechnicianFormDialogState extends ConsumerState<TechnicianFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _techNoController;
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _rateController;

  late CommissionMode _mode;
  late bool _isActive;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final t = widget.technician;
    _techNoController = TextEditingController(text: t?.techNo ?? '');
    _nameController = TextEditingController(text: t?.name ?? '');
    _phoneController = TextEditingController(text: t?.phone ?? '');
    _rateController = TextEditingController(
      text: t?.rateValue != null ? t!.rateValue!.toStringAsFixed(0) : '',
    );
    _mode = t?.commissionMode ?? CommissionMode.inherit;
    _isActive = t?.isActive ?? true;
  }

  @override
  void dispose() {
    _techNoController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final rateVal = double.tryParse(_rateController.text.trim());
    final success = await ref.read(technicianNotifierProvider.notifier).saveTechnician(
          id: widget.technician?.id,
          techNo: _techNoController.text.trim(),
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          commissionMode: _mode,
          rateValue: rateVal,
          isActive: _isActive,
        );

    if (!mounted) return;
    setState(() => _isSaving = false);
    if (success) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    final isEditing = widget.technician != null;

    return AlertDialog(
      title: Text(isEditing ? s.editTechnician : s.addTechnician),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _techNoController,
                decoration: InputDecoration(
                  labelText: '${s.techNo} *',
                  hintText: 'e.g. 01, 08',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? s.techNo : null,
              ),
              const SizedBox(height: AppSizes.padding),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: '${s.techName} *',
                  hintText: 'e.g. Champa, Mali',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? s.techName : null,
              ),
              const SizedBox(height: AppSizes.padding),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: s.techPhone,
                  hintText: 'e.g. 020 9999 8888',
                ),
              ),
              const SizedBox(height: AppSizes.padding),
              DropdownButtonFormField<CommissionMode>(
                value: _mode,
                decoration: InputDecoration(labelText: s.commissionMode),
                items: [
                  DropdownMenuItem(
                    value: CommissionMode.inherit,
                    child: Text(s.inheritStore),
                  ),
                  DropdownMenuItem(
                    value: CommissionMode.percent,
                    child: Text(s.percentage),
                  ),
                  DropdownMenuItem(
                    value: CommissionMode.fixed,
                    child: Text(s.fixedAmount),
                  ),
                ],
                onChanged: (v) => setState(() => _mode = v ?? CommissionMode.inherit),
              ),
              if (_mode != CommissionMode.inherit) ...[
                const SizedBox(height: AppSizes.padding),
                TextFormField(
                  controller: _rateController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: _mode == CommissionMode.percent
                        ? '${s.percentage} (e.g. 35)'
                        : '${s.fixedAmount} LAK (e.g. 50000)',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return null;
                    final n = double.tryParse(v);
                    if (n == null || n < 0) return 'Invalid';
                    return null;
                  },
                ),
              ],
              const SizedBox(height: AppSizes.padding),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_isActive ? s.activeStatus : s.onLeaveStatus),
                value: _isActive,
                onChanged: (v) => setState(() => _isActive = v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(s.save),
        ),
      ],
    );
  }
}
