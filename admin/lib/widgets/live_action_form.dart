import 'package:flutter/material.dart';

import '../ops/background_op.dart';
import '../state/app_state.dart';
import 'device_picker_field.dart';
import 'merchant_phone_field.dart';
import 'pending_form.dart';

class LiveActionPage extends StatefulWidget {
  const LiveActionPage({
    super.key,
    required this.appState,
    required this.description,
    required this.onSubmit,
    this.title = '',
    this.fields = const [],
    this.submitLabel = '提交',
    this.notifiesWhatsApp = false,
    this.onSuccess,
  });

  final AppState appState;
  final String title;
  final String description;
  final List<FormFieldSpec> fields;
  final String submitLabel;
  final bool notifiesWhatsApp;
  final Future<Map<String, dynamic>> Function(Map<String, String> values) onSubmit;
  final VoidCallback? onSuccess;

  @override
  State<LiveActionPage> createState() => _LiveActionPageState();
}

class _LiveActionPageState extends State<LiveActionPage> {
  late final Map<String, TextEditingController> _text;
  late final Map<String, String> _dropdown;
  String? _message;

  @override
  void initState() {
    super.initState();
    _text = {
      for (final f in widget.fields)
        if (f.options == null) f.id: TextEditingController(text: f.initial),
    };
    _dropdown = {
      for (final f in widget.fields)
        if (f.options != null)
          f.id: f.options!.contains(f.initial) && f.initial.isNotEmpty ? f.initial : f.options!.first,
    };
  }

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Existing merchant/staff lookup. New numbers (create / replace newPhone) stay plain.
  bool _lookupExistingPhone(FormFieldSpec f) {
    if (f.id == 'newPhone') return false;
    if (f.id == 'ownerPhone' || f.id == 'oldPhone') return true;
    if (f.id != 'phone') return false;
    if (widget.fields.any((x) => x.id == 'trialDays')) return false;
    if (widget.fields.any((x) => x.id == 'ownerPhone')) return false;
    return true;
  }

  Map<String, String> _values() {
    final out = <String, String>{};
    for (final f in widget.fields) {
      out[f.id] = f.options != null ? (_dropdown[f.id] ?? '') : (_text[f.id]?.text.trim() ?? '');
    }
    return out;
  }

  Future<void> _submit() async {
    for (final f in widget.fields) {
      if (!f.requiredField) continue;
      final value = _values()[f.id] ?? '';
      if (value.isEmpty) {
        setState(() => _message = '请填写：${f.label}');
        return;
      }
    }
    final values = _values();
    final title = widget.title.trim().isEmpty ? widget.submitLabel : widget.title.trim();
    final labels = {for (final f in widget.fields) f.id: f.label};
    final slip = formatAdminOpSlip(
      title: title,
      fields: {
        for (final e in values.entries) (labels[e.key] ?? e.key): e.value,
      },
    );
    final submit = widget.onSubmit;
    final appState = widget.appState;
    popAndRunBackground(
      context,
      appState: appState,
      title: title,
      slipText: slip,
      run: () async {
        await submit(values);
      },
      onSuccess: widget.onSuccess,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Material(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(12),
          child: ListTile(
            leading: const Icon(Icons.cloud_done_outlined),
            title: const Text('已接线 · 写服务器 → Sheet'),
            subtitle: Text(widget.description),
          ),
        ),
        const SizedBox(height: 16),
        for (final f in widget.fields) ...[
          if (f.options != null)
            DropdownButtonFormField<String>(
              value: _dropdown[f.id],
              decoration: InputDecoration(labelText: f.label, helperText: f.hint),
              items: [
                for (final o in f.options!) DropdownMenuItem(value: o, child: Text(o)),
              ],
              onChanged: (v) => setState(() => _dropdown[f.id] = v ?? f.options!.first),
            )
          else if (f.id == 'deviceId')
            DevicePickerField(
              appState: widget.appState,
              controller: _text[f.id]!,
              phoneController: _text['phone'],
              label: f.label,
              hint: f.hint,
              requiredField: f.requiredField,
            )
          else if (_lookupExistingPhone(f))
            MerchantPhoneField(
              appState: widget.appState,
              controller: _text[f.id]!,
              label: f.label,
              hint: f.hint,
            )
          else
            TextField(
              controller: _text[f.id],
              keyboardType: f.keyboard,
              obscureText: f.obscure,
              decoration: InputDecoration(labelText: f.label, hintText: f.hint),
            ),
          const SizedBox(height: 12),
        ],
        FilledButton(
          onPressed: _submit,
          child: Text(widget.submitLabel),
        ),
        if (widget.notifiesWhatsApp) ...[
          const SizedBox(height: 8),
          Text('成功后将排队 WhatsApp 通知', style: Theme.of(context).textTheme.bodySmall),
        ],
        if (_message != null) ...[
          const SizedBox(height: 12),
          Text(
            _message!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
      ],
    );
  }
}
