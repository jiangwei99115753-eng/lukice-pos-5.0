import 'package:flutter/material.dart';

import '../ops/background_op.dart';
import '../ops/job_titles.dart';
import '../state/app_state.dart';
import '../widgets/merchant_phone_field.dart';
import '../widgets/pending_form.dart';
import '../widgets/quick_ops.dart';

class StaffListPage extends StatefulWidget {
  const StaffListPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<StaffListPage> createState() => _StaffListPageState();
}

class _StaffListPageState extends State<StaffListPage> {
  final _phone = TextEditingController();
  Future<Map<String, dynamic>>? _future;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  void _search() {
    final phone = _phone.text.trim();
    if (phone.isEmpty) {
      setState(() => _future = widget.appState.client.merchantStaffAll(q: null).then(
            (rows) => <String, dynamic>{'staff': rows, 'owner': <String, dynamic>{}},
          ));
      return;
    }
    setState(() => _future = widget.appState.client.merchantStaff(ownerPhone: phone));
  }

  Future<void> _staffAct(String action, Map<String, dynamic> r, String ownerPhone) async {
    final phone = '${r['phone'] ?? ''}';
    if (phone.isEmpty) return;
    final client = widget.appState.client;
    switch (action) {
      case 'password':
        await pushLiveOp(
          context,
          appState: widget.appState,
          title: '改员工密码',
          description: '独立改密。',
          submitLabel: '改密',
          fields: [
            FormFieldSpec(id: 'phone', label: '电话', initial: phone, requiredField: true),
            const FormFieldSpec(id: 'password', label: '新密码', obscure: true, requiredField: true),
          ],
          onSubmit: (v) => client.merchantSetPassword(phone: v['phone']!, password: v['password']!),
        );
        break;
      case 'prefixes':
        await pushLiveOp(
          context,
          appState: widget.appState,
          title: '菜单权限',
          description: 'ALL=菜；空=默认 d。换汇独立菜单编号 x，例 d+x / ALL+x。',
          notifiesWhatsApp: true,
          submitLabel: '保存',
          fields: [
            FormFieldSpec(id: 'phone', label: '电话', initial: phone, requiredField: true),
            FormFieldSpec(
              id: 'prefixes',
              label: 'allowedMenuPrefixes',
              hint: 'ALL=菜；空=默认 d；换汇加 x',
              initial: '${r['allowed_menu_prefixes'] ?? ''}',
            ),
          ],
          onSubmit: (v) => client.merchantSetPrefixes(phone: v['phone']!, prefixes: v['prefixes']),
        );
        break;
      case 'replace':
        await pushLiveOp(
          context,
          appState: widget.appState,
          title: '替换员工',
          description: '替换电话（同 userId）。',
          notifiesWhatsApp: true,
          submitLabel: '替换',
          fields: [
            FormFieldSpec(id: 'oldPhone', label: '原电话', initial: phone, requiredField: true),
            const FormFieldSpec(id: 'newPhone', label: '新电话', keyboard: TextInputType.phone, requiredField: true),
            const FormFieldSpec(id: 'password', label: '新密码', obscure: true),
            FormFieldSpec(id: 'displayName', label: '显示名', initial: '${r['display_name'] ?? ''}'),
            jobTitleField(initial: '${r['job_title'] ?? ''}'),
          ],
          onSubmit: (v) => client.merchantReplaceStaff(
            oldPhone: v['oldPhone']!,
            newPhone: v['newPhone']!,
            displayName: v['displayName'],
            password: v['password'],
            jobTitle: v['jobTitle'],
          ),
        );
        break;
      case 'suspend':
      case 'resume':
      case 'delete':
        if (action == 'delete') {
          final ok = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('删除员工？'),
              content: Text('将删除 $phone，不可恢复。'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
                FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('删除')),
              ],
            ),
          );
          if (ok != true) return;
          runAdminBackgroundOp(
            widget.appState,
            title: '删除员工',
            slipText: formatAdminOpSlip(title: '删除员工', fields: {'电话': phone}),
            run: () => client.merchantDelete(phone: phone),
            onSuccess: _search,
          );
        } else {
          final suspend = action == 'suspend';
          runAdminBackgroundOp(
            widget.appState,
            title: suspend ? '停用员工' : '恢复员工',
            slipText: formatAdminOpSlip(
              title: suspend ? '停用员工' : '恢复员工',
              fields: {'电话': phone},
            ),
            run: () => client.loginUserStatus(phone: phone, status: suspend ? 'disabled' : 'active'),
            onSuccess: _search,
          );
        }
        return;
    }
    _search();
  }

  Future<void> _addStaff() async {
    await pushLiveOp(
      context,
      appState: widget.appState,
      title: '添加员工',
      description: '员工挂在店主下，默认继承菜单权限。配额不足会自动抬 maxExtraStaff。',
      notifiesWhatsApp: true,
      submitLabel: '添加',
      fields: [
        FormFieldSpec(
          id: 'ownerPhone',
          label: '店主电话',
          keyboard: TextInputType.phone,
          initial: _phone.text.trim(),
          requiredField: true,
        ),
        const FormFieldSpec(id: 'phone', label: '员工电话', keyboard: TextInputType.phone, requiredField: true),
        const FormFieldSpec(id: 'password', label: '密码', obscure: true, initial: 'Aa123456'),
        const FormFieldSpec(id: 'displayName', label: '显示名', requiredField: true),
        jobTitleField(),
      ],
      onSubmit: (v) => widget.appState.client.merchantAddStaff(
        ownerPhone: v['ownerPhone']!,
        phone: v['phone']!,
        displayName: v['displayName']!,
        password: v['password'],
        jobTitle: v['jobTitle'],
      ),
    );
    _search();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: _addStaff,
        child: const Icon(Icons.person_add_outlined),
      ),
      body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: MerchantPhoneField(
                  appState: widget.appState,
                  controller: _phone,
                  label: '店主电话（空=全部员工）',
                  hint: '空查总表；后几位唯一匹配会补全',
                  onCompleted: (_) => _search(),
                  onSubmitted: _search,
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: _search, child: const Text('查询')),
            ],
          ),
        ),
        Expanded(
          child: _future == null
              ? Center(
                  child: FilledButton.tonal(
                    onPressed: _search,
                    child: const Text('查看全部员工'),
                  ),
                )
              : FutureBuilder<Map<String, dynamic>>(
                  future: _future,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snap.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text('${snap.error}', textAlign: TextAlign.center),
                        ),
                      );
                    }
                    final body = snap.data ?? const {};
                    final owner = body['owner'] is Map ? Map<String, dynamic>.from(body['owner'] as Map) : <String, dynamic>{};
                    final staff = (body['staff'] as List? ?? const [])
                        .whereType<Map>()
                        .map((e) => e.cast<String, dynamic>())
                        .toList(growable: false);
                    return RefreshIndicator(
                      onRefresh: () async => _search(),
                      child: ListView(
                        padding: const EdgeInsets.only(bottom: 24),
                        children: [
                          if (owner.isNotEmpty)
                            ListTile(
                              leading: const Icon(Icons.storefront_outlined),
                              title: Text('${owner['displayName'] ?? owner['display_name'] ?? owner['phone'] ?? '-'}'),
                              subtitle: Text('店主 ${owner['phone'] ?? ''}'),
                            )
                          else
                            ListTile(
                              leading: const Icon(Icons.groups_outlined),
                              title: Text('全部员工 ${staff.length} 人'),
                              subtitle: const Text('空查询走 staff-all；点条目可改密 / 权限 / 替换'),
                            ),
                          const Divider(height: 1),
                          if (staff.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(32),
                              child: Center(child: Text('暂无员工')),
                            )
                          else
                            ...staff.map(
                              (r) => ListTile(
                                leading: const Icon(Icons.badge_outlined),
                                title: Text('${r['display_name'] ?? r['phone'] ?? r['id']}'),
                                subtitle: Text(
                                  '${r['phone'] ?? ''} · ${r['job_title'] ?? ''} · ${r['user_status'] ?? ''}'
                                  '${r['owner_name'] != null || r['owner_phone'] != null ? ' · 店 ${r['owner_name'] ?? r['owner_phone']}' : ''}'
                                  '${r['allowed_menu_prefixes'] != null && '${r['allowed_menu_prefixes']}'.isNotEmpty ? '\n菜单 ${r['allowed_menu_prefixes']}' : ''}',
                                ),
                                isThreeLine: '${r['allowed_menu_prefixes'] ?? ''}'.isNotEmpty || r['owner_phone'] != null,
                                trailing: PopupMenuButton<String>(
                                  onSelected: (v) => _staffAct(v, r, '${owner['phone'] ?? r['owner_phone'] ?? ''}'),
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(value: 'password', child: Text('改密')),
                                    PopupMenuItem(value: 'prefixes', child: Text('菜单权限')),
                                    PopupMenuItem(value: 'replace', child: Text('替换')),
                                    PopupMenuItem(value: 'suspend', child: Text('停用')),
                                    PopupMenuItem(value: 'resume', child: Text('恢复')),
                                    PopupMenuItem(value: 'delete', child: Text('删除')),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    ),
    );
  }
}
