import 'package:flutter/material.dart';

import '../nav/admin_catalog.dart';
import '../ops/background_op.dart';
import '../state/app_state.dart';

const _grantable = grantablePermissionKeys;

enum OperatorActionKind { edit, suspend, resume, delete }

class OperatorsListPage extends StatefulWidget {
  const OperatorsListPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<OperatorsListPage> createState() => _OperatorsListPageState();
}

class _OperatorsListPageState extends State<OperatorsListPage> {
  late Future<List<Map<String, dynamic>>> _future = widget.appState.client.operators();

  void _reload() => setState(() => _future = widget.appState.client.operators());

  void _runBg(String title, Map<String, String> fields, Future<void> Function() fn) {
    runAdminBackgroundOp(
      widget.appState,
      title: title,
      slipText: formatAdminOpSlip(title: title, fields: fields),
      run: fn,
      onSuccess: () {
        if (mounted) _reload();
      },
    );
  }

  Future<void> _edit(Map<String, dynamic> row) async {
    final t = widget.appState.t;
    final isSuper = row['isSuper'] == true;
    final name = TextEditingController(text: '${row['displayName'] ?? ''}');
    final password = TextEditingController();
    final selected = {...((row['permissions'] as List?)?.whereType<String>() ?? _grantable)};
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(isSuper ? t('super') : t('edit')),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: name, decoration: InputDecoration(labelText: t('displayName'))),
                  TextField(
                    controller: password,
                    obscureText: true,
                    decoration: InputDecoration(labelText: t('newPassword')),
                  ),
                  if (!isSuper) ...[
                    const SizedBox(height: 12),
                    Align(alignment: Alignment.centerLeft, child: Text(t('permissions'))),
                    for (final key in _grantable)
                      CheckboxListTile(
                        dense: true,
                        value: selected.contains(key),
                        title: Text(widget.appState.t('m.$key', fallback: permissionLabels[key] ?? key)),
                        onChanged: (v) => setLocal(() {
                          if (v == true) {
                            selected.add(key);
                          } else {
                            selected.remove(key);
                          }
                        }),
                      ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('save'))),
          ],
        ),
      ),
    );
    if (saved != true) return;
    final displayName = name.text.trim();
    final newPassword = password.text;
    final perms = selected.toList();
    _runBg('改业务员', {'电话': '${row['phone'] ?? ''}', '姓名': displayName}, () {
      return widget.appState.client.updateOperator(
        '${row['id']}',
        displayName: displayName,
        permissions: isSuper ? null : perms,
        password: newPassword.isEmpty ? null : newPassword,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.appState.t;
    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: FutureBuilder(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${snap.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton.tonal(onPressed: _reload, child: Text(t('retry'))),
                  ],
                ),
              ),
            );
          }
          final rows = snap.data ?? const [];
          if (rows.isEmpty) {
            return ListView(children: [SizedBox(height: 120), Center(child: Text(t('noOperators')))]);
          }
          return ListView.separated(
            itemCount: rows.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final r = rows[i];
              final isSuper = r['isSuper'] == true;
              final suspended = r['status'] == 'suspended';
              final perms = (r['permissions'] as List?)?.whereType<String>().toList() ?? const [];
              return ListTile(
                leading: Icon(isSuper ? Icons.verified_user_outlined : Icons.badge_outlined),
                title: Text('${r['displayName'] ?? r['phone']}'),
                subtitle: Text(
                  '${r['phone']} · ${isSuper ? t('super') : t('adminRole')} · ${suspended ? t('statusSuspended') : t('statusActive')}\n'
                  '${isSuper ? t('allPerms') : perms.map((p) => t('m.$p', fallback: permissionLabels[p] ?? p)).join('、')}',
                ),
                isThreeLine: true,
                trailing: isSuper
                    ? IconButton(tooltip: t('edit'), onPressed: () => _edit(r), icon: const Icon(Icons.edit_outlined))
                    : PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'edit') _edit(r);
                          if (v == 'suspend') {
                            _runBg('停用业务员', {'电话': '${r['phone'] ?? ''}'}, () => widget.appState.client.suspendOperator('${r['id']}'));
                          }
                          if (v == 'resume') {
                            _runBg('恢复业务员', {'电话': '${r['phone'] ?? ''}'}, () => widget.appState.client.resumeOperator('${r['id']}'));
                          }
                          if (v == 'delete') _confirmDelete(r);
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(value: 'edit', child: Text(t('edit'))),
                          if (suspended)
                            PopupMenuItem(value: 'resume', child: Text(t('resume')))
                          else
                            PopupMenuItem(value: 'suspend', child: Text(t('suspend'))),
                          PopupMenuItem(value: 'delete', child: Text(t('delete'))),
                        ],
                      ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(Map<String, dynamic> row) async {
    final t = widget.appState.t;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('f.operatorDelete', fallback: t('delete'))),
        content: Text('${t('confirmDelete')}\n${row['displayName'] ?? row['phone']}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('delete'))),
        ],
      ),
    );
    if (ok == true) {
      _runBg('删除业务员', {'电话': '${row['phone'] ?? ''}', '姓名': '${row['displayName'] ?? ''}'}, () {
        return widget.appState.client.deleteOperator('${row['id']}');
      });
    }
  }
}

class OperatorCreatePage extends StatefulWidget {
  const OperatorCreatePage({super.key, required this.appState});
  final AppState appState;

  @override
  State<OperatorCreatePage> createState() => _OperatorCreatePageState();
}

class _OperatorCreatePageState extends State<OperatorCreatePage> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _selected = {..._grantable};
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final t = widget.appState.t;
    final phone = _phone.text.trim();
    final password = _password.text;
    if (phone.isEmpty || password.length < 6) {
      setState(() => _message = t('passwordMin6'));
      return;
    }
    final displayName = _name.text.trim();
    final perms = _selected.toList();
    final client = widget.appState.client;
    setState(() {
      _phone.clear();
      _password.clear();
      _name.clear();
      _message = null;
    });
    runAdminBackgroundOp(
      widget.appState,
      title: t('f.operatorCreate', fallback: t('create')),
      slipText: formatAdminOpSlip(
        title: '新建业务员',
        fields: {'电话': phone, '姓名': displayName},
      ),
      run: () => client.createOperator(
        phone: phone,
        password: password,
        displayName: displayName,
        permissions: perms,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.appState.t;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(t('f.operatorCreate', fallback: t('create'))),
          subtitle: Text(t('operatorCreateHint')),
        ),
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(labelText: t('phone')),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _name,
          decoration: InputDecoration(labelText: t('displayName')),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _password,
          obscureText: true,
          decoration: InputDecoration(labelText: t('password')),
        ),
        const SizedBox(height: 16),
        Text(t('permissions'), style: Theme.of(context).textTheme.titleSmall),
        for (final key in _grantable)
          CheckboxListTile(
            value: _selected.contains(key),
            title: Text(t('m.$key', fallback: permissionLabels[key] ?? key)),
            onChanged: (v) => setState(() {
              if (v == true) {
                _selected.add(key);
              } else {
                _selected.remove(key);
              }
            }),
          ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(t('create')),
        ),
        if (_message != null) ...[
          const SizedBox(height: 12),
          Text(_message!),
        ],
      ],
    );
  }
}

class OperatorActionPage extends StatefulWidget {
  const OperatorActionPage({super.key, required this.appState, required this.kind});
  final AppState appState;
  final OperatorActionKind kind;

  @override
  State<OperatorActionPage> createState() => _OperatorActionPageState();
}

class _OperatorActionPageState extends State<OperatorActionPage> {
  late Future<List<Map<String, dynamic>>> _future = widget.appState.client.operators();
  String? _selectedId;
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _selectedPerms = <String>{..._grantable};
  bool _busy = false;
  String? _message;
  bool _ok = false;

  @override
  void dispose() {
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _filter(List<Map<String, dynamic>> all) {
    switch (widget.kind) {
      case OperatorActionKind.edit:
        return all;
      case OperatorActionKind.suspend:
        return all.where((r) => r['isSuper'] != true && r['status'] != 'suspended').toList(growable: false);
      case OperatorActionKind.resume:
        return all.where((r) => r['isSuper'] != true && r['status'] == 'suspended').toList(growable: false);
      case OperatorActionKind.delete:
        return all.where((r) => r['isSuper'] != true).toList(growable: false);
    }
  }

  void _applyRow(Map<String, dynamic>? row) {
    _name.text = '${row?['displayName'] ?? ''}';
    _password.clear();
    _selectedPerms
      ..clear()
      ..addAll((row?['permissions'] as List?)?.whereType<String>() ?? _grantable);
  }

  Map<String, dynamic>? _find(List<Map<String, dynamic>> rows, String? id) {
    if (id == null) return null;
    for (final r in rows) {
      if ('${r['id']}' == id) return r;
    }
    return null;
  }

  Future<void> _submit(Map<String, dynamic> row) async {
    final id = '${row['id']}';
    final displayName = _name.text.trim();
    final newPassword = _password.text;
    final perms = _selectedPerms.toList();
    final isSuper = row['isSuper'] == true;
    final title = switch (widget.kind) {
      OperatorActionKind.edit => '改业务员',
      OperatorActionKind.suspend => '停用业务员',
      OperatorActionKind.resume => '恢复业务员',
      OperatorActionKind.delete => '删除业务员',
    };
    if (widget.kind == OperatorActionKind.delete) _selectedId = null;
    runAdminBackgroundOp(
      widget.appState,
      title: title,
      slipText: formatAdminOpSlip(
        title: title,
        fields: {'电话': '${row['phone'] ?? ''}', '姓名': displayName},
      ),
      run: () async {
        switch (widget.kind) {
          case OperatorActionKind.edit:
            await widget.appState.client.updateOperator(
              id,
              displayName: displayName,
              permissions: isSuper ? null : perms,
              password: newPassword.isEmpty ? null : newPassword,
            );
            break;
          case OperatorActionKind.suspend:
            await widget.appState.client.suspendOperator(id);
            break;
          case OperatorActionKind.resume:
            await widget.appState.client.resumeOperator(id);
            break;
          case OperatorActionKind.delete:
            await widget.appState.client.deleteOperator(id);
            break;
        }
      },
      onSuccess: () {
        if (mounted) setState(() => _future = widget.appState.client.operators());
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.appState.t;
    return FutureBuilder(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting && !_busy) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${snap.error}', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton.tonal(
                    onPressed: () => setState(() => _future = widget.appState.client.operators()),
                    child: Text(t('retry')),
                  ),
                ],
              ),
            ),
          );
        }
        final rows = _filter(snap.data ?? const []);
        if (rows.isEmpty) {
          return ListView(children: [SizedBox(height: 120), Center(child: Text(t('noOperators')))]);
        }
        final selected = _find(rows, _selectedId);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              value: selected == null ? null : _selectedId,
              decoration: InputDecoration(
                labelText: t('pickOperator'),
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final r in rows)
                  DropdownMenuItem(
                    value: '${r['id']}',
                    child: Text(
                      '${r['displayName'] ?? r['phone']} · ${r['phone']} · '
                      '${r['status'] == 'suspended' ? t('statusSuspended') : t('statusActive')}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) => setState(() {
                _selectedId = v;
                _applyRow(_find(rows, v));
                _message = null;
              }),
            ),
            if (selected != null) ...[
              const SizedBox(height: 16),
              if (widget.kind == OperatorActionKind.edit) ...[
                TextField(controller: _name, decoration: InputDecoration(labelText: t('displayName'))),
                const SizedBox(height: 12),
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: InputDecoration(labelText: t('newPassword')),
                ),
                if (selected['isSuper'] != true) ...[
                  const SizedBox(height: 16),
                  Text(t('permissions'), style: Theme.of(context).textTheme.titleSmall),
                  for (final key in _grantable)
                    CheckboxListTile(
                      value: _selectedPerms.contains(key),
                      title: Text(t('m.$key', fallback: permissionLabels[key] ?? key)),
                      onChanged: (v) => setState(() {
                        if (v == true) {
                          _selectedPerms.add(key);
                        } else {
                          _selectedPerms.remove(key);
                        }
                      }),
                    ),
                ],
              ] else
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.badge_outlined),
                  title: Text('${selected['displayName'] ?? selected['phone']}'),
                  subtitle: Text(
                    '${selected['phone']}\n'
                    '${selected['isSuper'] == true ? t('super') : t('adminRole')} · '
                    '${selected['status'] == 'suspended' ? t('statusSuspended') : t('statusActive')}',
                  ),
                  isThreeLine: true,
                ),
              if (widget.kind == OperatorActionKind.delete) ...[
                const SizedBox(height: 8),
                Text(t('confirmDelete'), style: Theme.of(context).textTheme.bodySmall),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : () => _submit(selected),
                child: _busy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(switch (widget.kind) {
                        OperatorActionKind.edit => t('save'),
                        OperatorActionKind.suspend => t('suspend'),
                        OperatorActionKind.resume => t('resume'),
                        OperatorActionKind.delete => t('delete'),
                      }),
              ),
              if (_message != null) ...[
                const SizedBox(height: 12),
                Text(
                  _message!,
                  style: TextStyle(color: _ok ? Colors.green.shade800 : Colors.red.shade800),
                ),
              ],
            ],
          ],
        );
      },
    );
  }
}
