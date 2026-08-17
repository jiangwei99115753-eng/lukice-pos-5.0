import 'package:flutter/material.dart';

import '../api/admin_api_client.dart';
import '../ops/background_op.dart';
import '../state/app_state.dart';
import 'device_picker_field.dart';
import 'merchant_phone_field.dart';
import 'quick_ops.dart';

Future<void> pushRechargeOp(
  BuildContext context, {
  required AppState appState,
  String? phone,
  String? deviceId,
  bool requireDevice = false,
  String description = '选月套餐或年套餐。默认 6 个月 / 1 年及对应金额，不必改就不用手填。',
  VoidCallback? onSuccess,
}) {
  return pushQuickOp(
    context,
    title: '商户充值',
    body: RechargeActionPage(
      appState: appState,
      initialPhone: phone,
      initialDeviceId: deviceId,
      requireDevice: requireDevice,
      description: description,
      onSuccess: onSuccess,
    ),
  );
}

class RechargeActionPage extends StatefulWidget {
  const RechargeActionPage({
    super.key,
    required this.appState,
    this.initialPhone,
    this.initialDeviceId,
    this.requireDevice = false,
    this.description = '选月套餐或年套餐。默认 6 个月 / 1 年及对应金额，不必改就不用手填。',
    this.onSuccess,
  });

  final AppState appState;
  final String? initialPhone;
  final String? initialDeviceId;
  final bool requireDevice;
  final String description;
  final VoidCallback? onSuccess;

  @override
  State<RechargeActionPage> createState() => _RechargeActionPageState();
}

class _RechargeActionPageState extends State<RechargeActionPage> {
  late final TextEditingController _phone = TextEditingController(text: widget.initialPhone ?? '');
  late final TextEditingController _deviceId = TextEditingController(text: widget.initialDeviceId ?? '');
  late final TextEditingController _months = TextEditingController();
  late final TextEditingController _amount = TextEditingController();
  String _plan = 'month';
  BillingConfigInfo? _info;
  Object? _loadError;
  bool _loading = true;
  bool _busy = false;
  String? _message;
  bool _ok = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _phone.dispose();
    _deviceId.dispose();
    _months.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final info = await widget.appState.client.billingConfig();
      if (!mounted) return;
      setState(() {
        _info = info;
        _loading = false;
        _applyPlan(_plan, info);
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _loadError = err;
        _loading = false;
      });
    }
  }

  void _applyPlan(String plan, BillingConfigInfo info) {
    final q = plan == 'year' ? info.year : info.month;
    _months.text = '${q.months}';
    _amount.text = '${q.amount}';
  }

  BillingPlanQuote? get _quote {
    final info = _info;
    if (info == null) return null;
    return _plan == 'year' ? info.year : info.month;
  }

  Future<void> _submit() async {
    final phone = _phone.text.trim();
    if (phone.isEmpty) {
      setState(() {
        _ok = false;
        _message = '请填写商户电话';
      });
      return;
    }
    final deviceIds = _deviceId.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (widget.requireDevice && deviceIds.isEmpty) {
      setState(() {
        _ok = false;
        _message = '请勾选至少一台设备';
      });
      return;
    }
    final plan = _plan;
    final months = _months.text.trim();
    final amount = _amount.text.trim();
    final client = widget.appState.client;
    popAndRunBackground(
      context,
      appState: widget.appState,
      title: '商户充值',
      slipText: formatAdminOpSlip(
        title: '商户充值',
        fields: {
          '电话': phone,
          '套餐': plan,
          '月数': months,
          '金额': amount,
          '设备': deviceIds.join(','),
        },
      ),
      run: () => client.loginRecharge(
        phone: phone,
        plan: plan,
        months: months,
        amount: amount,
        deviceIds: deviceIds,
      ),
      onSuccess: widget.onSuccess,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$_loadError', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.tonal(onPressed: _load, child: const Text('重试')),
            ],
          ),
        ),
      );
    }
    final quote = _quote;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Material(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(12),
          child: ListTile(
            leading: const Icon(Icons.add_card_outlined),
            title: const Text('按机充值'),
            subtitle: Text('${widget.description}\n填电话后自动列出该商户全部账号下的设备；一台自动勾选，多台请勾选或全选。'),
          ),
        ),
        const SizedBox(height: 16),
        MerchantPhoneField(
          appState: widget.appState,
          controller: _phone,
          label: '商户电话',
          enabled: !_busy,
        ),
        const SizedBox(height: 12),
        DevicePickerField(
          appState: widget.appState,
          controller: _deviceId,
          phoneController: _phone,
          label: widget.requireDevice ? '设备' : '设备（可空=账号席位）',
          hint: widget.requireDevice ? '勾选要充值的机，可全选' : '勾选要充值的机；不选=账号席位',
          requiredField: widget.requireDevice,
          enabled: !_busy,
          multiSelect: true,
          companyScope: true,
          showAccount: true,
          loader: (phone) => widget.appState.client.billingDevices(phone: phone),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _plan,
          decoration: InputDecoration(
            labelText: '套餐',
            helperText: quote == null
                ? null
                : '默认 ${quote.months} 个月 / ${quote.amount} LAK / ${quote.days} 天',
          ),
          items: [
            DropdownMenuItem(
              value: 'month',
              child: Text('月套餐（${_info?.month.months ?? 6} 个月）'),
            ),
            DropdownMenuItem(
              value: 'year',
              child: Text('年套餐（${_info?.year.months ?? 12} 个月）'),
            ),
          ],
          onChanged: _busy
              ? null
              : (v) {
                  final next = v ?? 'month';
                  setState(() {
                    _plan = next;
                    if (_info != null) _applyPlan(next, _info!);
                  });
                },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _months,
          enabled: !_busy,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: '月数',
            hintText: '默认即可，需要时再改',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _amount,
          enabled: !_busy,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: '金额 LAK',
            hintText: '默认即可，需要时再改',
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('充值'),
        ),
        const SizedBox(height: 8),
        Text('成功后将排队 WhatsApp 通知', style: Theme.of(context).textTheme.bodySmall),
        if (_message != null) ...[
          const SizedBox(height: 12),
          Text(
            _message!,
            style: TextStyle(color: _ok ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.error),
          ),
        ],
      ],
    );
  }
}
