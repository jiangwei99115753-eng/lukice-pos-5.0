import 'package:flutter/material.dart';

import '../api/admin_api_client.dart';
import '../nav/admin_catalog.dart';
import '../ops/background_op.dart';
import '../state/app_state.dart';
import '../widgets/live_action_form.dart';
import '../ops/job_titles.dart';
import '../widgets/pending_form.dart';
import '../widgets/recharge_action.dart';
import 'login_repair_page.dart';
import 'quota_pages.dart';

const _devicePickHint = '先填电话自动列出；一台自动选，多台请点选。不要手填 ID。';
const _devicePickRequiredHint = '必选一台。先填电话自动列出，一台自动选。';

class SheetSyncPage extends StatefulWidget {
  const SheetSyncPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<SheetSyncPage> createState() => _SheetSyncPageState();
}

class _SheetSyncPageState extends State<SheetSyncPage> {
  late Future<OpsAlertsInfo> _future = widget.appState.client.opsAlerts();
  bool _busy = false;

  void _reload() => setState(() => _future = widget.appState.client.opsAlerts());

  Future<void> _syncNow() async {
    final client = widget.appState.client;
    runAdminBackgroundOp(
      widget.appState,
      title: '立即同步 Sheet',
      slipText: formatAdminOpSlip(title: '立即同步 Sheet'),
      run: () => client.sheetSyncNow(),
      onSuccess: () {
        if (mounted) _reload();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: FutureBuilder<OpsAlertsInfo>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text('${snap.error}', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton.tonal(onPressed: _reload, child: const Text('重试')),
              ],
            );
          }
          final info = snap.data;
          if (info == null) return const SizedBox.shrink();
          final sheet = info.sheet;
          final totals = info.totals;
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              ListTile(
                leading: Icon(
                  sheet.disconnected ? Icons.cloud_off : Icons.cloud_done_outlined,
                  color: sheet.disconnected ? Colors.red : (sheet.ok ? Colors.green : Colors.orange),
                ),
                title: Text('Sheet · ${sheet.status}'),
                subtitle: Text(sheet.message),
              ),
              ListTile(
                title: const Text('GAS'),
                subtitle: Text(sheet.gasPing == null ? '未配置' : (sheet.gasPing == true ? '可写（登录修复可用）' : '无响应，登录修复不可用')),
              ),
              ListTile(
                title: const Text('同步'),
                subtitle: Text('lastOk ${sheet.lastOkAt ?? '-'} · stale ${sheet.staleSeconds ?? '-'}s · ${sheet.latencyMs ?? '-'}ms'),
                trailing: widget.appState.identity?.isSuper == true
                    ? (_busy
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                        : FilledButton.tonal(onPressed: _syncNow, child: const Text('立即同步')))
                    : null,
              ),
              const Divider(),
              ListTile(
                title: const Text('用户 / 设备'),
                subtitle: Text(
                  '用户 ${totals['activeUsers'] ?? 0} · 已批准 ${totals['approvedDevices'] ?? 0} · '
                  '在线 ${totals['onlineDevices'] ?? 0}（${info.onlineWindowHours}h）· '
                  '待批 ${totals['pendingDevices'] ?? 0} · 锁定 ${totals['lockedDevices'] ?? 0}',
                ),
              ),
              if (info.alerts.isEmpty)
                const ListTile(title: Text('无告警'))
              else
                for (final a in info.alerts)
                  ListTile(
                    leading: Icon(
                      a.isError ? Icons.error : Icons.warning_amber_outlined,
                      color: a.isError ? Colors.red : Colors.orange,
                    ),
                    title: Text(a.message),
                    subtitle: Text(a.code),
                  ),
              if (info.companies.isNotEmpty) ...[
                const Divider(),
                const ListTile(title: Text('不匹配商户')),
                for (final c in info.companies)
                  ListTile(
                    leading: const Icon(Icons.storefront_outlined),
                    title: Text(c.displayName?.isNotEmpty == true ? c.displayName! : (c.phone ?? c.companyId)),
                    subtitle: Text(c.issues.join('\n')),
                    isThreeLine: c.issues.length > 1,
                  ),
              ],
              const Divider(),
              if (sheet.sources.isEmpty)
                const ListTile(title: Text('暂无 ingest 记录'))
              else
                for (final r in sheet.sources)
                  ListTile(
                    title: Text('${r['source'] ?? ''}'),
                    subtitle: Text('ok ${r['lastOkAt'] ?? '-'} · err ${r['lastError'] ?? '无'}'),
                  ),
            ],
          );
        },
      ),
    );
  }
}

Widget? loginActionBody(AppState appState, AdminFeature id) {
  final client = appState.client;
  switch (id) {
    case AdminFeature.deviceUnlock:
      return LiveActionPage(
        appState: appState,
        description: '清 lockStatus；若 deviceStatus=locked 会改回 approved。先填电话再点选设备。一批请用「修登录」。',
        notifiesWhatsApp: true,
        submitLabel: '解锁',
        fields: const [
          FormFieldSpec(id: 'phone', label: '被锁账号电话', keyboard: TextInputType.phone, requiredField: true),
          FormFieldSpec(id: 'deviceId', label: '设备', hint: _devicePickRequiredHint, requiredField: true),
        ],
        onSubmit: (v) => client.loginUnlock(phone: v['phone']!, deviceId: v['deviceId']),
      );
    case AdminFeature.loginRepair:
      return LoginRepairPage(appState: appState);
    case AdminFeature.deviceApprove:
      return LiveActionPage(
        appState: appState,
        description: '批准 pending 设备。无批准则新机无法登录。超配额时自动抬配额。先填电话再点选。',
        notifiesWhatsApp: true,
        submitLabel: '批准',
        fields: const [
          FormFieldSpec(id: 'phone', label: '商户电话', keyboard: TextInputType.phone, requiredField: true),
          FormFieldSpec(id: 'deviceId', label: '设备', hint: _devicePickRequiredHint, requiredField: true),
        ],
        onSubmit: (v) => client.loginApprove(phone: v['phone']!, deviceId: v['deviceId']),
      );
    case AdminFeature.deviceRevoke:
      return LiveActionPage(
        appState: appState,
        description: '拒绝或撤销设备授权。先填电话再点选要撤销的机。',
        submitLabel: '拒绝 / 撤销',
        fields: const [
          FormFieldSpec(id: 'phone', label: '商户电话', keyboard: TextInputType.phone, requiredField: true),
          FormFieldSpec(id: 'deviceId', label: '设备', hint: _devicePickRequiredHint, requiredField: true),
        ],
        onSubmit: (v) => client.loginRevoke(phone: v['phone']!, deviceId: v['deviceId']),
      );
    case AdminFeature.deviceLock:
      return LiveActionPage(
        appState: appState,
        description: '锁定设备登录（Warning 00123 / 00127）。先填电话再点选，禁止空=全号。',
        notifiesWhatsApp: true,
        submitLabel: '锁定',
        fields: const [
          FormFieldSpec(id: 'phone', label: '商户电话', keyboard: TextInputType.phone, requiredField: true),
          FormFieldSpec(id: 'deviceId', label: '设备', hint: _devicePickRequiredHint, requiredField: true),
        ],
        onSubmit: (v) => client.loginLock(phone: v['phone']!, deviceId: v['deviceId']),
      );
    case AdminFeature.deviceDisable:
      return LiveActionPage(
        appState: appState,
        description: 'GAS 软停用机：清主设备、deviceStatus=disabled，并撤销该机会话。不是登录锁。',
        notifiesWhatsApp: true,
        submitLabel: '停用机',
        fields: const [
          FormFieldSpec(id: 'phone', label: '商户电话', keyboard: TextInputType.phone, requiredField: true),
          FormFieldSpec(id: 'deviceId', label: '设备', hint: _devicePickRequiredHint, requiredField: true),
        ],
        onSubmit: (v) => client.deviceDisableSoft(phone: v['phone']!, deviceId: v['deviceId']!),
      );
    case AdminFeature.deviceEnable:
      return LiveActionPage(
        appState: appState,
        description: '启用已软停用的机（deviceStatus=disabled → approved）。登录锁请用「解锁」；pending 请用「启用（解锁+批准）」。',
        notifiesWhatsApp: true,
        submitLabel: '启用机',
        fields: const [
          FormFieldSpec(id: 'phone', label: '商户电话', keyboard: TextInputType.phone, requiredField: true),
          FormFieldSpec(id: 'deviceId', label: '设备', hint: _devicePickRequiredHint, requiredField: true),
        ],
        onSubmit: (v) => client.deviceEnableSoft(phone: v['phone']!, deviceId: v['deviceId']!),
      );
    case AdminFeature.deviceQuota:
      return DeviceQuotaPage(appState: appState);
    case AdminFeature.staffQuota:
      return StaffQuotaPage(appState: appState);
    case AdminFeature.merchantSuspend:
      return LiveActionPage(
        appState: appState,
        description: '停用帐户（帐户锁定），商户无法再登录。',
        notifiesWhatsApp: true,
        submitLabel: '停用',
        fields: const [FormFieldSpec(id: 'phone', label: '商户 / 员工电话', keyboard: TextInputType.phone, requiredField: true)],
        onSubmit: (v) => client.loginUserStatus(phone: v['phone']!, status: 'disabled'),
      );
    case AdminFeature.merchantResume:
      return LiveActionPage(
        appState: appState,
        description: '恢复已停用帐户。',
        notifiesWhatsApp: true,
        submitLabel: '恢复',
        fields: const [FormFieldSpec(id: 'phone', label: '商户 / 员工电话', keyboard: TextInputType.phone, requiredField: true)],
        onSubmit: (v) => client.loginUserStatus(phone: v['phone']!, status: 'active'),
      );
    case AdminFeature.billingRecharge:
      return RechargeActionPage(
        appState: appState,
        description: '按机充值。选设备写入该机席位；空=账号级席位。默认 6 个月 / 1 年及对应金额。',
      );
    case AdminFeature.merchantCreate:
      return LiveActionPage(
        appState: appState,
        description: '经 GAS 新建商户（试用席位）。成功后若该店已订「开户」类才会 WA。六类订阅默认全关，到「收信/订阅」再开。详见「开户说明」。',
        notifiesWhatsApp: true,
        submitLabel: '创建商户',
        fields: const [
          FormFieldSpec(id: 'phone', label: '电话', keyboard: TextInputType.phone, requiredField: true),
          FormFieldSpec(id: 'password', label: '初始密码', obscure: true, requiredField: true),
          FormFieldSpec(id: 'displayName', label: '商户名称', requiredField: true),
          FormFieldSpec(id: 'posMode', label: '收银模式', options: ['retail', 'restaurant'], initial: 'retail'),
          FormFieldSpec(id: 'trialDays', label: '试用天数', keyboard: TextInputType.number, initial: '30'),
          FormFieldSpec(id: 'prefixes', label: '菜单权限编号', hint: 'ALL=菜；空=默认 d；换汇加 x，例 d+x / ALL+x'),
          FormFieldSpec(id: 'whatsappTo', label: '收信号', hint: '可空，默认用电话'),
        ],
        onSubmit: (v) => client.merchantCreate(
          phone: v['phone']!,
          password: v['password']!,
          displayName: v['displayName']!,
          posMode: v['posMode'],
          trialDays: v['trialDays'],
          prefixes: v['prefixes'],
          whatsappTo: v['whatsappTo'],
        ),
      );
    case AdminFeature.staffCreate:
      return LiveActionPage(
        appState: appState,
        description: '员工挂在店主下，默认继承菜单权限。职位：会计=公司报表；销售/员工=普通店员。配额不足会自动抬 maxExtraStaff。',
        notifiesWhatsApp: true,
        submitLabel: '添加员工',
        fields: [
          const FormFieldSpec(id: 'ownerPhone', label: '店主电话', keyboard: TextInputType.phone, requiredField: true),
          const FormFieldSpec(id: 'phone', label: '员工电话', keyboard: TextInputType.phone, requiredField: true),
          const FormFieldSpec(id: 'password', label: '密码', obscure: true, initial: 'Aa123456'),
          const FormFieldSpec(id: 'displayName', label: '显示名', requiredField: true),
          jobTitleField(),
        ],
        onSubmit: (v) => client.merchantAddStaff(
          ownerPhone: v['ownerPhone']!,
          phone: v['phone']!,
          displayName: v['displayName']!,
          password: v['password'],
          jobTitle: v['jobTitle'],
        ),
      );
    case AdminFeature.staffReplace:
      return LiveActionPage(
        appState: appState,
        description: '替换员工电话（同 userId）。会清该员工设备，可选改密。',
        notifiesWhatsApp: true,
        submitLabel: '替换',
        fields: [
          const FormFieldSpec(id: 'oldPhone', label: '原员工电话', keyboard: TextInputType.phone, requiredField: true),
          const FormFieldSpec(id: 'newPhone', label: '新员工电话', keyboard: TextInputType.phone, requiredField: true),
          const FormFieldSpec(id: 'password', label: '新密码', obscure: true),
          const FormFieldSpec(id: 'displayName', label: '新显示名'),
          jobTitleField(),
        ],
        onSubmit: (v) => client.merchantReplaceStaff(
          oldPhone: v['oldPhone']!,
          newPhone: v['newPhone']!,
          displayName: v['displayName'],
          password: v['password'],
          jobTitle: v['jobTitle'],
        ),
      );
    case AdminFeature.merchantPassword:
      return LiveActionPage(
        appState: appState,
        description: '独立改密。不改电话、不换员工。密码至少 6 位。',
        submitLabel: '改密',
        fields: const [
          FormFieldSpec(id: 'phone', label: '商户 / 员工电话', keyboard: TextInputType.phone, requiredField: true),
          FormFieldSpec(id: 'password', label: '新密码', obscure: true, requiredField: true),
        ],
        onSubmit: (v) => client.merchantSetPassword(phone: v['phone']!, password: v['password']!),
      );
    case AdminFeature.menuPrefixes:
      return LiveActionPage(
        appState: appState,
        description: '编号：菜 a/j…；换汇独立 x。空/ALL=店管含 General；指定 l+j 不含 General（要 General 请加 a）。换汇需加 x，例 d+x / ALL+x。',
        notifiesWhatsApp: true,
        submitLabel: '保存权限',
        fields: const [
          FormFieldSpec(id: 'phone', label: '商户 / 员工电话', keyboard: TextInputType.phone, requiredField: true),
          FormFieldSpec(id: 'prefixes', label: 'allowedMenuPrefixes', hint: '空/ALL=店管含 General；l+j 不含 a；换汇加 x'),
        ],
        onSubmit: (v) => client.merchantSetPrefixes(phone: v['phone']!, prefixes: v['prefixes']),
      );
    case AdminFeature.merchantWhatsappTo:
      return null;
    case AdminFeature.merchantDelete:
      return LiveActionPage(
        appState: appState,
        description: '永久删除。若为店主，将同时删除下属员工。不可恢复。',
        submitLabel: '删除',
        fields: const [FormFieldSpec(id: 'phone', label: '商户 / 员工电话', keyboard: TextInputType.phone, requiredField: true)],
        onSubmit: (v) => client.merchantDelete(phone: v['phone']!),
      );
    case AdminFeature.deviceSetPrimary:
      return LiveActionPage(
        appState: appState,
        description: '设主设备（报表下载等依赖主设备）。目标必须已批准。',
        notifiesWhatsApp: true,
        submitLabel: '设为主设备',
        fields: const [
          FormFieldSpec(id: 'phone', label: '商户电话', keyboard: TextInputType.phone, requiredField: true),
          FormFieldSpec(id: 'deviceId', label: '设备', hint: _devicePickRequiredHint, requiredField: true),
        ],
        onSubmit: (v) => client.deviceSetPrimary(phone: v['phone']!, deviceId: v['deviceId']!),
      );
    case AdminFeature.deviceUnbind:
      return LiveActionPage(
        appState: appState,
        description: '硬删设备并释放配额。主设备若还有其它已批准机，须先换主或停用。',
        submitLabel: '解绑',
        fields: const [
          FormFieldSpec(id: 'phone', label: '商户电话', keyboard: TextInputType.phone, requiredField: true),
          FormFieldSpec(id: 'deviceId', label: '设备', hint: _devicePickRequiredHint, requiredField: true),
        ],
        onSubmit: (v) => client.deviceUnbind(phone: v['phone']!, deviceId: v['deviceId']!),
      );
    case AdminFeature.merchantEdit:
      return LiveActionPage(
        appState: appState,
        description: '改店名 / 收银模式 / 职位。不改电话、不改密。职位：会计=公司报表；销售/员工=普通店员。',
        submitLabel: '保存资料',
        fields: [
          const FormFieldSpec(id: 'phone', label: '商户 / 员工电话', keyboard: TextInputType.phone, requiredField: true),
          const FormFieldSpec(id: 'displayName', label: '显示名'),
          const FormFieldSpec(id: 'posMode', label: '收银模式', options: ['（不改）', 'retail', 'restaurant'], initial: '（不改）'),
          jobTitleField(),
        ],
        onSubmit: (v) => client.merchantUpdate(
          phone: v['phone']!,
          displayName: v['displayName'],
          posMode: v['posMode'] == '（不改）' ? null : v['posMode'],
          jobTitle: v['jobTitle'],
        ),
      );
    case AdminFeature.billingAdjust:
      return LiveActionPage(
        appState: appState,
        description: '纠错到期日，不收钱。填天数（可负）或直接写 expiresAt。记 PG recharge_log opType=adjust。',
        submitLabel: '纠错',
        fields: const [
          FormFieldSpec(id: 'phone', label: '商户电话', keyboard: TextInputType.phone, requiredField: true),
          FormFieldSpec(id: 'deviceId', label: '设备', hint: '$_devicePickHint 不选=账号席位'),
          FormFieldSpec(id: 'days', label: '调整天数（可负）', keyboard: TextInputType.number),
          FormFieldSpec(id: 'expiresAt', label: '或直接到期日 ISO / YYYY-MM-DD'),
          FormFieldSpec(id: 'note', label: '备注', initial: 'admin-adjust'),
        ],
        onSubmit: (v) => client.billingAdjust(
          phone: v['phone']!,
          deviceId: v['deviceId'],
          days: v['days'],
          expiresAt: v['expiresAt'],
          note: v['note'],
        ),
      );
    case AdminFeature.waSendReport:
      return LiveActionPage(
        appState: appState,
        description: '仅超管。必须填 shopKey（禁止空=全网）。该店须已订阅日报/月报，且总闸已开。发给该店 whatsapp_to。',
        notifiesWhatsApp: true,
        submitLabel: '立即发送',
        fields: const [
          FormFieldSpec(id: 'kind', label: '类型', options: ['daily', 'monthly'], initial: 'daily'),
          FormFieldSpec(id: 'shopKey', label: 'shopKey（必填）', requiredField: true),
          FormFieldSpec(id: 'dateKey', label: '日报日期 YYYY-MM-DD（可空=今天）'),
          FormFieldSpec(id: 'monthKey', label: '月报 YYYY-MM（可空=本月）'),
        ],
        onSubmit: (v) {
          final shopKey = (v['shopKey'] ?? '').trim();
          if (shopKey.isEmpty) {
            throw Exception('必须填写 shopKey，禁止空=全网');
          }
          return client.waSendReport(
            kind: v['kind'] ?? 'daily',
            shopKey: shopKey,
            dateKey: v['dateKey'],
            monthKey: v['monthKey'],
          );
        },
      );
    case AdminFeature.systemPassword:
      return LiveActionPage(
        appState: appState,
        description: '改当前业务员自己的登录密码。不影响商户 POS。至少 6 位，须填旧密码。',
        submitLabel: '改密',
        fields: const [
          FormFieldSpec(id: 'oldPassword', label: '旧密码', obscure: true, requiredField: true),
          FormFieldSpec(id: 'password', label: '新密码', obscure: true, requiredField: true),
        ],
        onSubmit: (v) => client.changeMyPassword(oldPassword: v['oldPassword']!, password: v['password']!),
      );
    default:
      return null;
  }
}

class HomeAlertsBanner extends StatelessWidget {
  const HomeAlertsBanner({super.key, required this.info, this.onOpenSync});

  final OpsAlertsInfo? info;
  final VoidCallback? onOpenSync;

  @override
  Widget build(BuildContext context) {
    if (info == null) return const SizedBox.shrink();
    final alerts = info!.alerts;
    if (alerts.isEmpty && info!.sheet.ok) return const SizedBox.shrink();
    final worst = alerts.any((a) => a.isError) || info!.sheet.disconnected;
    final text = alerts.isEmpty ? info!.sheet.message : alerts.map((a) => a.message).join(' · ');
    return Material(
      color: worst ? Colors.red.shade50 : Colors.orange.shade50,
      child: ListTile(
        leading: Icon(worst ? Icons.error : Icons.warning_amber_outlined, color: worst ? Colors.red : Colors.orange),
        title: Text(worst ? '需要处理' : '告警'),
        subtitle: Text(text, maxLines: 3, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_right),
        onTap: onOpenSync,
      ),
    );
  }
}
