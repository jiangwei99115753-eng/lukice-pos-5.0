import 'dart:async';

import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../util/device_list.dart';
import 'merchant_phone_field.dart';

/// Human-readable row for a device from `GET /ops/devices`.
String adminDeviceOptionLabel(Map<String, dynamic> row, {bool showAccount = false}) {
  final machine = '${row['machine_no'] ?? ''}'.trim();
  final model = '${row['model'] ?? ''}'.trim();
  final status = '${row['device_status'] ?? row['status'] ?? ''}'.trim();
  final lock = '${row['lock_status'] ?? ''}'.trim().toLowerCase();
  final fail = int.tryParse('${row['fail_count'] ?? ''}') ?? 0;
  final name = '${row['display_name'] ?? row['displayName'] ?? ''}'.trim();
  final id = '${row['device_id'] ?? ''}'.trim();
  final shortId = id.length > 14 ? '${id.substring(0, 10)}…' : id;
  final lockLabel = lock == 'locked' || fail > 0 ? (fail > 0 ? '输错锁×$fail' : '输错锁') : '';
  final parts = <String>[
    if (machine.isNotEmpty) '机$machine',
    if (showAccount && name.isNotEmpty) name,
    if (model.isNotEmpty) model,
    if (lockLabel.isNotEmpty) lockLabel,
    if (status.isNotEmpty) status,
    if (shortId.isNotEmpty) shortId,
  ];
  return parts.isEmpty ? id : parts.join(' · ');
}

/// Auto-loads devices for the phone field. One device → auto-select; several → pick.
/// [multiSelect]: checkboxes + 全选（充值一商户多机 / 多账号）。
class DevicePickerField extends StatefulWidget {
  const DevicePickerField({
    super.key,
    required this.appState,
    required this.controller,
    this.phoneController,
    this.label = '设备',
    this.hint,
    this.requiredField = false,
    this.enabled = true,
    this.multiSelect = false,
    this.companyScope = false,
    this.loader,
    this.showAccount = false,
  });

  final AppState appState;
  final TextEditingController controller;
  final TextEditingController? phoneController;
  final String label;
  final String? hint;
  final bool requiredField;
  final bool enabled;
  final bool multiSelect;
  final bool companyScope;
  final Future<List<Map<String, dynamic>>> Function(String phone)? loader;
  final bool showAccount;

  @override
  State<DevicePickerField> createState() => _DevicePickerFieldState();
}

class _DevicePickerFieldState extends State<DevicePickerField> {
  List<Map<String, dynamic>> _devices = [];
  bool _loading = false;
  String? _error;
  Timer? _debounce;
  String _lastQuery = '';

  String get _selected => widget.controller.text.trim();

  List<String> get _selectedIds =>
      _selected.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

  bool _isPicked(String id) => _selectedIds.contains(id);

  @override
  void initState() {
    super.initState();
    widget.phoneController?.addListener(_onPhoneChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.phoneController?.removeListener(_onPhoneChanged);
    super.dispose();
  }

  void _onPhoneChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _reload);
  }

  Future<void> _reload() async {
    final phone = widget.phoneController?.text.trim() ?? '';
    if (phone.length < 4) {
      if (!mounted) return;
      if (_lastQuery.isNotEmpty) widget.controller.clear();
      setState(() {
        _devices = [];
        _loading = false;
        _error = null;
        _lastQuery = phone;
      });
      return;
    }
    if (_lastQuery == phone && _devices.isNotEmpty && !_loading) return;
    final phoneChanged = _lastQuery.isNotEmpty && _lastQuery != phone;
    if (phoneChanged) widget.controller.clear();
    _lastQuery = phone;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = widget.loader != null
          ? await widget.loader!(phone)
          : await widget.appState.client.devicesOverview(q: phone);
      final filtered = dedupeDevicesForAdmin(
        widget.companyScope || widget.loader != null ? rows : _filterForPhone(rows, phone),
      );
      if (!mounted || _lastQuery != phone) return;
      final known = filtered
          .map((d) => '${d['device_id'] ?? ''}'.trim())
          .where((id) => id.isNotEmpty)
          .toSet();
      final initialIds = _selectedIds;
      var next = filtered;
      for (final id in initialIds) {
        if (id.isNotEmpty && !known.contains(id)) {
          next = [
            {'device_id': id, 'machine_no': '', 'model': '', 'device_status': ''},
            ...next,
          ];
          known.add(id);
        }
      }
      List<String> pick = [for (final id in initialIds) if (known.contains(id) || id.isEmpty) id];
      if (pick.isEmpty) {
        if (next.length == 1) {
          final only = '${next.first['device_id'] ?? ''}'.trim();
          if (only.isNotEmpty) pick = [only];
        }
      } else if (!widget.multiSelect && next.length == 1 && widget.requiredField) {
        pick = ['${next.first['device_id'] ?? ''}'.trim()];
      }
      widget.controller.text = pick.join(',');
      final full = uniquePhoneFromRows(next, phone);
      if (full != null && widget.phoneController != null) {
        _lastQuery = full;
        applyCompletedPhone(widget.phoneController!, full);
      }
      setState(() {
        _devices = next;
        _loading = false;
      });
    } catch (err) {
      if (!mounted || _lastQuery != phone) return;
      setState(() {
        _loading = false;
        _error = '$err';
      });
    }
  }

  List<Map<String, dynamic>> _filterForPhone(List<Map<String, dynamic>> rows, String phone) {
    final q = phone.replaceAll(RegExp(r'\D'), '');
    if (q.length < 6) return rows;
    final mine = rows.where((r) {
      final p = '${r['phone'] ?? ''}'.replaceAll(RegExp(r'\D'), '');
      return p.contains(q) || q.contains(p);
    }).toList();
    return mine.isNotEmpty ? mine : rows;
  }

  void _select(String deviceId) {
    widget.controller.text = deviceId;
    setState(() {});
  }

  void _toggleMulti(String deviceId, bool selected) {
    final next = {..._selectedIds};
    if (selected) {
      next.add(deviceId);
    } else {
      next.remove(deviceId);
    }
    widget.controller.text = next.join(',');
    setState(() {});
  }

  void _selectAll() {
    widget.controller.text = _devices
        .map((d) => '${d['device_id'] ?? ''}'.trim())
        .where((id) => id.isNotEmpty)
        .join(',');
    setState(() {});
  }

  void _clearAll() {
    widget.controller.text = '';
    setState(() {});
  }

  Widget? _deviceSubtitle(Map<String, dynamic> row) {
    final phone = '${row['phone'] ?? ''}'.trim();
    final name = '${row['display_name'] ?? row['displayName'] ?? ''}'.trim();
    final bits = <String>[
      if (name.isNotEmpty && !(widget.showAccount || widget.companyScope)) name,
      if (phone.isNotEmpty) phone,
    ];
    if (bits.isEmpty) return null;
    return Text(bits.join(' · '));
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.appState.t;
    final phone = widget.phoneController?.text.trim() ?? '';
    return InputDecorator(
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.hint,
        enabled: widget.enabled,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_loading) const LinearProgressIndicator(minHeight: 2),
          if (phone.length < 4)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Text(t('device.pickHint'), style: Theme.of(context).textTheme.bodySmall),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            )
          else ...[
            if (_devices.isEmpty && !_loading)
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 4),
                child: Text(
                  widget.requiredField ? t('device.noneForPhone') : t('device.noneAccountSeat'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (_devices.length == 1)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(t('device.autoSelected'), style: Theme.of(context).textTheme.bodySmall),
              )
            else if (_devices.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  widget.multiSelect ? t('device.chooseSome') : t('device.chooseOne'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (widget.multiSelect && _devices.length > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('${t('device.selected')} ${_selectedIds.length} / ${_devices.length}'),
                    TextButton(onPressed: widget.enabled ? _selectAll : null, child: Text(t('device.selectAll'))),
                    TextButton(onPressed: widget.enabled ? _clearAll : null, child: Text(t('device.clearAll'))),
                  ],
                ),
              ),
            if (!widget.requiredField && !widget.multiSelect)
              RadioListTile<String>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(t('device.accountSeat')),
                value: '',
                groupValue: _selected,
                onChanged: widget.enabled ? (v) => _select(v ?? '') : null,
              ),
            if (widget.multiSelect)
              for (final row in _devices)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(adminDeviceOptionLabel(row, showAccount: widget.showAccount || widget.companyScope)),
                  subtitle: _deviceSubtitle(row),
                  value: _isPicked('${row['device_id'] ?? ''}'),
                  onChanged: widget.enabled
                      ? (v) => _toggleMulti('${row['device_id'] ?? ''}', v == true)
                      : null,
                )
            else
              for (final row in _devices)
                RadioListTile<String>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(adminDeviceOptionLabel(row, showAccount: widget.showAccount)),
                  subtitle: _deviceSubtitle(row),
                  value: '${row['device_id'] ?? ''}',
                  groupValue: _selected,
                  onChanged: widget.enabled ? (v) => _select(v ?? '') : null,
                ),
          ],
        ],
      ),
    );
  }
}
