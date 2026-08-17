import 'package:flutter/material.dart';

class FormFieldSpec {
  const FormFieldSpec({
    required this.id,
    required this.label,
    this.hint,
    this.keyboard = TextInputType.text,
    this.obscure = false,
    this.options,
    this.initial = '',
    this.requiredField = false,
  });

  final String id;
  final String label;
  final String? hint;
  final TextInputType keyboard;
  final bool obscure;
  final List<String>? options;
  final String initial;
  final bool requiredField;
}

class PendingFormPage extends StatefulWidget {
  const PendingFormPage({
    super.key,
    required this.description,
    required this.fields,
    this.submitLabel = '提交',
    this.notifiesWhatsApp = false,
  });

  final String description;
  final List<FormFieldSpec> fields;
  final String submitLabel;
  final bool notifiesWhatsApp;

  @override
  State<PendingFormPage> createState() => _PendingFormPageState();
}

class _PendingFormPageState extends State<PendingFormPage> {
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
        if (f.options != null) f.id: (f.initial.isNotEmpty ? f.initial : f.options!.first),
    };
  }

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    for (final f in widget.fields) {
      if (!f.requiredField) continue;
      final value = f.options != null ? (_dropdown[f.id] ?? '') : (_text[f.id]?.text.trim() ?? '');
      if (value.isEmpty) {
        setState(() => _message = '请填写：${f.label}');
        return;
      }
    }
    setState(() {
      _message = widget.notifiesWhatsApp
          ? '服务器尚未接线。成功后将排队 WhatsApp 通知。'
          : '服务器尚未接线，操作未发送。';
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_message!)));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Material(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          child: ListTile(
            leading: const Icon(Icons.cloud_off_outlined),
            title: const Text('待接线'),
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
          else
            TextField(
              controller: _text[f.id],
              keyboardType: f.keyboard,
              obscureText: f.obscure,
              decoration: InputDecoration(labelText: f.label, hintText: f.hint),
            ),
          const SizedBox(height: 12),
        ],
        FilledButton(onPressed: _submit, child: Text(widget.submitLabel)),
        if (widget.notifiesWhatsApp) ...[
          const SizedBox(height: 8),
          Text('成功后将排队 WhatsApp 通知', style: Theme.of(context).textTheme.bodySmall),
        ],
        if (_message != null) ...[
          const SizedBox(height: 12),
          Text(_message!),
        ],
      ],
    );
  }
}

class PendingListPage extends StatelessWidget {
  const PendingListPage({
    super.key,
    required this.description,
    this.emptyHint = '暂无数据（服务器尚未接线）',
    this.rows = const [],
    this.onAdd,
    this.addLabel = '新增',
  });

  final String description;
  final String emptyHint;
  final List<PendingListRow> rows;
  final VoidCallback? onAdd;
  final String addLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: ListTile(
            leading: const Icon(Icons.cloud_off_outlined),
            title: const Text('待接线'),
            subtitle: Text(description),
            trailing: onAdd == null ? null : TextButton(onPressed: onAdd, child: Text(addLabel)),
          ),
        ),
        Expanded(
          child: rows.isEmpty
              ? ListView(children: [SizedBox(height: 80), Center(child: Text(emptyHint))])
              : ListView.separated(
                  itemCount: rows.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final r = rows[i];
                    return ListTile(
                      leading: Icon(r.icon ?? Icons.circle_outlined),
                      title: Text(r.title),
                      subtitle: r.subtitle == null ? null : Text(r.subtitle!),
                      onTap: r.onTap,
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class PendingListRow {
  const PendingListRow({required this.title, this.subtitle, this.icon, this.onTap});
  final String title;
  final String? subtitle;
  final IconData? icon;
  final VoidCallback? onTap;
}
