import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../ops/background_op.dart';
import '../state/app_state.dart';
import '../widgets/pending_form.dart';
import '../widgets/quick_ops.dart';

List<Map<String, dynamic>> _list(Map<String, dynamic> body, String key) {
  final raw = body[key];
  if (raw is! List) return const [];
  return raw.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList(growable: false);
}

class _MenuPgLoader extends StatefulWidget {
  const _MenuPgLoader({required this.appState, required this.builder});
  final AppState appState;
  final Widget Function(BuildContext context, Map<String, dynamic> body, VoidCallback reload) builder;

  @override
  State<_MenuPgLoader> createState() => _MenuPgLoaderState();
}

class _MenuPgLoaderState extends State<_MenuPgLoader> {
  late Future<Map<String, dynamic>> _future = widget.appState.client.menuPg();

  void _reload() => setState(() => _future = widget.appState.client.menuPg());

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ListView(
              children: [
                const SizedBox(height: 80),
                Padding(padding: const EdgeInsets.all(24), child: Text('${snap.error}', textAlign: TextAlign.center)),
              ],
            );
          }
          return widget.builder(context, snap.data ?? const {}, _reload);
        },
      ),
    );
  }
}

class MenuCategoriesPage extends StatelessWidget {
  const MenuCategoriesPage({super.key, required this.appState});
  final AppState appState;

  Future<void> _rename(BuildContext context, Map<String, dynamic> r, VoidCallback reload) async {
    await pushLiveOp(
      context,
      appState: appState,
      title: '改分类',
      description: '按原大类/分类批量改名。保存后请到「同步到 Sheet」推送给商户。',
      submitLabel: '保存',
      fields: [
        FormFieldSpec(id: 'fromGroup', label: '原大类', initial: '${r['group'] ?? ''}'),
        FormFieldSpec(id: 'fromCategory', label: '原分类', initial: '${r['category'] ?? ''}'),
        FormFieldSpec(id: 'fromGroupCode', label: '原大类编号', initial: '${r['groupCode'] ?? ''}'),
        FormFieldSpec(id: 'fromCategoryCode', label: '原分类编号', initial: '${r['categoryCode'] ?? ''}'),
        FormFieldSpec(id: 'group', label: '新大类', initial: '${r['group'] ?? ''}'),
        FormFieldSpec(id: 'category', label: '新分类', initial: '${r['category'] ?? ''}'),
        FormFieldSpec(id: 'groupCode', label: '新大类编号', initial: '${r['groupCode'] ?? ''}'),
        FormFieldSpec(id: 'categoryCode', label: '新分类编号', initial: '${r['categoryCode'] ?? ''}'),
      ],
      onSubmit: (v) => appState.client.menuCategoryUpdate(
        fromGroup: v['fromGroup'],
        fromCategory: v['fromCategory'],
        fromGroupCode: v['fromGroupCode'],
        fromCategoryCode: v['fromCategoryCode'],
        group: v['group'],
        category: v['category'],
        groupCode: v['groupCode'],
        categoryCode: v['categoryCode'],
      ),
    );
    reload();
  }

  Future<void> _create(BuildContext context, VoidCallback reload) async {
    await pushLiveOp(
      context,
      appState: appState,
      title: '新增大类',
      description: '只填大类名称即可。编号空=自动分配字母（a–z，x 留给换汇）。二级分类空=与大类同名。然后可「加商品」。',
      submitLabel: '创建',
      fields: const [
        FormFieldSpec(id: 'group', label: '大类名称', requiredField: true),
        FormFieldSpec(id: 'category', label: '二级分类（可空=同大类）'),
        FormFieldSpec(id: 'groupCode', label: '大类编号（可空=自动）', hint: '如 p；空则下一个空字母'),
        FormFieldSpec(id: 'categoryCode', label: '分类编号（可空=自动）', hint: '如 p1'),
      ],
      onSubmit: (v) => appState.client.menuCategoryCreate(
        group: v['group']!,
        category: v['category'],
        groupCode: v['groupCode'],
        categoryCode: v['categoryCode'],
      ),
    );
    reload();
  }

  void _addItems(BuildContext context, Map<String, dynamic>? r, VoidCallback reload) {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => Scaffold(
              appBar: AppBar(title: Text(appState.t('f.menuBulkAdd'))),
              body: MenuBulkAddPage(
                appState: appState,
                initialGroup: r == null ? null : '${r['group'] ?? ''}',
                initialCategory: r == null ? null : '${r['category'] ?? ''}',
                initialGroupCode: r == null ? null : '${r['groupCode'] ?? ''}',
                initialCategoryCode: r == null ? null : '${r['categoryCode'] ?? ''}',
              ),
            ),
          ),
        )
        .then((_) => reload());
  }

  @override
  Widget build(BuildContext context) {
    return _MenuPgLoader(
      appState: appState,
      builder: (context, body, reload) {
        final rows = _list(body, 'categories');
        return Stack(
          children: [
            if (rows.isEmpty)
              ListView(
                children: const [
                  SizedBox(height: 120),
                  Center(child: Text('暂无分类。点右下角新增大类，或到「同步到 Sheet」灌种子。')),
                ],
              )
            else
              ListView.separated(
                padding: const EdgeInsets.only(bottom: 96),
                itemCount: rows.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final r = rows[i];
                  final n = r['itemCount'] ?? r['item_count'] ?? r['count'];
                  return ListTile(
                    leading: const Icon(Icons.category_outlined),
                    title: Text('${r['group'] ?? ''} / ${r['category'] ?? ''}'),
                    subtitle: Text(
                      '${r['groupCode'] ?? '-'} · ${r['categoryCode'] ?? '-'}'
                      '${n == null ? '' : ' · $n 件'}',
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == 'rename') _rename(context, r, reload);
                        if (v == 'add') _addItems(context, r, reload);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'add', child: Text('加商品')),
                        PopupMenuItem(value: 'rename', child: Text('改名')),
                      ],
                    ),
                    onTap: () => _addItems(context, r, reload),
                  );
                },
              ),
            Positioned(
              right: 16,
              bottom: 16,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FloatingActionButton.extended(
                    heroTag: 'menuCatAddItems',
                    onPressed: () => _addItems(context, null, reload),
                    icon: const Icon(Icons.playlist_add_outlined),
                    label: const Text('加商品'),
                  ),
                  const SizedBox(height: 8),
                  FloatingActionButton.extended(
                    heroTag: 'menuCatCreate',
                    onPressed: () => _create(context, reload),
                    icon: const Icon(Icons.create_new_folder_outlined),
                    label: const Text('新增大类'),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class MenuBulkAddPage extends StatefulWidget {
  const MenuBulkAddPage({
    super.key,
    required this.appState,
    this.initialGroup,
    this.initialCategory,
    this.initialGroupCode,
    this.initialCategoryCode,
  });

  final AppState appState;
  final String? initialGroup;
  final String? initialCategory;
  final String? initialGroupCode;
  final String? initialCategoryCode;

  @override
  State<MenuBulkAddPage> createState() => _MenuBulkAddPageState();
}

class _MenuBulkAddPageState extends State<MenuBulkAddPage> {
  final _text = TextEditingController();
  String? _categoryCode;
  String? _message;
  bool _ok = false;
  List<Map<String, dynamic>> _categories = const [];
  bool _loadingCats = true;

  @override
  void initState() {
    super.initState();
    final hint = (widget.initialCategoryCode ?? '').trim();
    _categoryCode = hint.isEmpty ? null : hint;
    _loadCats();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _loadCats() async {
    try {
      final body = await widget.appState.client.menuPg();
      final rows = _list(body, 'categories');
      if (!mounted) return;
      setState(() {
        _categories = rows;
        _loadingCats = false;
        if (_categoryCode == null && rows.isNotEmpty) {
          _categoryCode = '${rows.first['categoryCode'] ?? ''}';
        }
      });
    } catch (err) {
      if (mounted) {
        setState(() {
          _loadingCats = false;
          _message = '$err';
        });
      }
    }
  }

  Map<String, dynamic>? get _selected {
    final code = _categoryCode;
    if (code == null || code.isEmpty) return null;
    for (final r in _categories) {
      if ('${r['categoryCode']}' == code) return r;
    }
    return null;
  }

  Future<void> _pickCsv() async {
    const type = XTypeGroup(label: 'sheet', extensions: ['csv', 'tsv', 'txt']);
    final file = await openFile(acceptedTypeGroups: const [type]);
    if (file == null) return;
    final name = file.name.toLowerCase();
    if (name.endsWith('.xlsx') || name.endsWith('.xls')) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请另存为 CSV，或从 Excel 复制粘贴到文本框')),
      );
      return;
    }
    final text = await file.readAsString();
    setState(() => _text.text = text);
  }

  Future<void> _submit() async {
    final text = _text.text.trim();
    if (text.isEmpty) {
      setState(() {
        _ok = false;
        _message = '请粘贴「名称 价格」或上传 csv';
      });
      return;
    }
    final sel = _selected;
    final categoryCode = _categoryCode ?? widget.initialCategoryCode;
    if (categoryCode == null || categoryCode.trim().isEmpty) {
      setState(() {
        _ok = false;
        _message = '请先选择大类 / 分类';
      });
      return;
    }
    setState(() => _message = null);
    Map<String, dynamic>? out;
    runAdminBackgroundOp(
      widget.appState,
      title: '批量加商品',
      slipText: formatAdminOpSlip(
        title: '批量加商品',
        fields: {
          '分类': '${sel?['group'] ?? widget.initialGroup ?? ''} / ${sel?['category'] ?? widget.initialCategory ?? categoryCode}',
        },
      ),
      run: () async {
        out = await widget.appState.client.menuItemBulk(
          text: text,
          group: '${sel?['group'] ?? widget.initialGroup ?? ''}',
          category: '${sel?['category'] ?? widget.initialCategory ?? ''}',
          groupCode: '${sel?['groupCode'] ?? widget.initialGroupCode ?? ''}',
          categoryCode: categoryCode,
        );
      },
      onSuccess: () {
        if (!mounted) return;
        final created = out?['created'];
        final skipped = out?['skipped'];
        final n = created is List ? created.length : 0;
        final s = skipped is List ? skipped.length : 0;
        setState(() {
          _ok = true;
          _message = '已加 $n 条${s == 0 ? '' : '，跳过 $s'}。请到「同步到 Sheet」推送给商户。';
          if (n > 0) _text.clear();
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final options = <DropdownMenuItem<String>>[
      for (final r in _categories)
        DropdownMenuItem(
          value: '${r['categoryCode']}',
          child: Text('${r['group'] ?? ''} / ${r['category'] ?? ''}  (${r['groupCode'] ?? ''}/${r['categoryCode'] ?? ''})'),
        ),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          leading: const Icon(Icons.playlist_add_outlined),
          title: Text(widget.appState.t('f.menuBulkAdd')),
          subtitle: const Text('选大类，粘贴「名称 价格」（或从 Excel 复制）。编号自动生成。xlsx 请另存 CSV。'),
        ),
        if (_loadingCats)
          const LinearProgressIndicator()
        else if (options.isEmpty)
          const ListTile(title: Text('还没有分类。请先到「分类」新增大类。'))
        else
          DropdownButtonFormField<String>(
            value: options.any((e) => e.value == _categoryCode) ? _categoryCode : options.first.value,
            decoration: const InputDecoration(labelText: '放到哪个大类 / 分类'),
            items: options,
            onChanged: (v) => setState(() => _categoryCode = v),
          ),
        const SizedBox(height: 12),
        TextField(
          controller: _text,
          maxLines: 12,
          decoration: const InputDecoration(
            labelText: '名称 价格（每行一条）',
            hintText: '啤酒 15000\n可乐 12000\n或 CSV：名称,价格',
            alignLabelWithHint: true,
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _pickCsv,
              icon: const Icon(Icons.upload_file_outlined),
              label: const Text('上传 csv / tsv'),
            ),
            FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.add),
              label: const Text('添加'),
            ),
          ],
        ),
        if (_message != null) ...[
          const SizedBox(height: 12),
          Text(_message!, style: TextStyle(color: _ok ? Colors.green.shade800 : Theme.of(context).colorScheme.error)),
        ],
      ],
    );
  }
}

class MenuItemsPage extends StatelessWidget {
  const MenuItemsPage({super.key, required this.appState});
  final AppState appState;

  Future<void> _edit(BuildContext context, Map<String, dynamic>? existing, VoidCallback reload) async {
    final isNew = existing == null;
    await pushLiveOp(
      context,
      appState: appState,
      title: isNew ? '新增商品' : '改商品',
      description: '真源在 PG。保存后请到「同步到 Sheet」推送给商户 App。',
      submitLabel: isNew ? '创建' : '保存',
      fields: [
        FormFieldSpec(id: 'code', label: '编号', initial: '${existing?['code'] ?? ''}', requiredField: !isNew),
        FormFieldSpec(id: 'name', label: '名称', initial: '${existing?['name'] ?? ''}', requiredField: true),
        FormFieldSpec(id: 'price', label: '价格', keyboard: TextInputType.number, initial: '${existing?['price'] ?? ''}'),
        FormFieldSpec(id: 'group', label: '大类', initial: '${existing?['group_name'] ?? existing?['group'] ?? ''}'),
        FormFieldSpec(id: 'category', label: '分类', initial: '${existing?['category_name'] ?? existing?['category'] ?? ''}'),
        FormFieldSpec(id: 'groupCode', label: '大类编号', initial: '${existing?['group_code'] ?? existing?['groupCode'] ?? ''}'),
        FormFieldSpec(id: 'categoryCode', label: '分类编号', initial: '${existing?['category_code'] ?? existing?['categoryCode'] ?? ''}'),
        FormFieldSpec(id: 'note', label: '备注', initial: '${existing?['note'] ?? ''}'),
        FormFieldSpec(id: 'imageUrl', label: 'imageUrl', initial: '${existing?['image_url'] ?? existing?['imageUrl'] ?? ''}'),
        FormFieldSpec(id: 'sortOrder', label: '排序', keyboard: TextInputType.number, initial: '${existing?['sort_order'] ?? existing?['sortOrder'] ?? '0'}'),
        FormFieldSpec(
          id: 'active',
          label: '上架',
          options: const ['true', 'false'],
          initial: existing?['active'] == false ? 'false' : 'true',
        ),
        FormFieldSpec(id: 'requiresSettlement', label: '需结算', initial: '${existing?['requires_settlement'] ?? existing?['requiresSettlement'] ?? ''}'),
        FormFieldSpec(id: 'supplierName', label: '供应商', initial: '${existing?['supplier_name'] ?? existing?['supplierName'] ?? ''}'),
        FormFieldSpec(id: 'supplierCost', label: '成本', keyboard: TextInputType.number, initial: '${existing?['supplier_cost'] ?? existing?['supplierCost'] ?? ''}'),
      ],
      onSubmit: (v) {
        final body = <String, dynamic>{
          if (v['code']?.isNotEmpty == true) 'code': v['code'],
          'name': v['name'],
          if (v['price']?.isNotEmpty == true) 'price': num.tryParse(v['price']!) ?? v['price'],
          if (v['group']?.isNotEmpty == true) 'group': v['group'],
          if (v['category']?.isNotEmpty == true) 'category': v['category'],
          if (v['groupCode']?.isNotEmpty == true) 'groupCode': v['groupCode'],
          if (v['categoryCode']?.isNotEmpty == true) 'categoryCode': v['categoryCode'],
          if (v['note']?.isNotEmpty == true) 'note': v['note'],
          if (v['imageUrl']?.isNotEmpty == true) 'imageUrl': v['imageUrl'],
          if (v['sortOrder']?.isNotEmpty == true) 'sortOrder': int.tryParse(v['sortOrder']!) ?? 0,
          'active': v['active'] != 'false',
          if (v['requiresSettlement']?.isNotEmpty == true) 'requiresSettlement': v['requiresSettlement'],
          if (v['supplierName']?.isNotEmpty == true) 'supplierName': v['supplierName'],
          if (v['supplierCost']?.isNotEmpty == true) 'supplierCost': num.tryParse(v['supplierCost']!) ?? v['supplierCost'],
        };
        return isNew ? appState.client.menuItemCreate(body) : appState.client.menuItemUpdate(body);
      },
    );
    reload();
  }

  Future<void> _delete(BuildContext context, Map<String, dynamic> r, VoidCallback reload) async {
    final code = '${r['code'] ?? r['id'] ?? ''}';
    if (code.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('下架商品？'),
        content: Text('$code · ${r['name'] ?? ''}（软删，可再导入）'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('下架')),
        ],
      ),
    );
    if (ok != true) return;
    runAdminBackgroundOp(
      appState,
      title: '下架商品',
      slipText: formatAdminOpSlip(
        title: '下架商品',
        fields: {'编号': code, '名称': '${r['name'] ?? ''}'},
      ),
      run: () => appState.client.menuItemDelete(code: code),
      onSuccess: reload,
    );
  }

  @override
  Widget build(BuildContext context) {
    return _MenuPgLoader(
      appState: appState,
      builder: (context, body, reload) {
        final rows = _list(body, 'items').where((r) => r['deleted'] != true).toList(growable: false);
        return Stack(
          children: [
            if (rows.isEmpty)
              ListView(children: const [SizedBox(height: 120), Center(child: Text('PG 暂无商品。请到「同步到 Sheet」灌入种子菜单，或点右下角新增。'))])
            else
              ListView.separated(
                padding: const EdgeInsets.only(bottom: 88),
                itemCount: rows.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final r = rows[i];
                  final off = r['active'] == false;
                  return ListTile(
                    leading: Icon(off ? Icons.visibility_off_outlined : Icons.fastfood_outlined),
                    title: Text('${r['name'] ?? r['code']}'),
                    subtitle: Text(
                      '${r['code'] ?? ''} · ${r['group_code'] ?? r['groupCode'] ?? ''}/${r['category_code'] ?? r['categoryCode'] ?? ''} · ${r['price'] ?? ''}'
                      '${r['note'] != null && '${r['note']}'.isNotEmpty ? '\n${r['note']}' : ''}',
                    ),
                    isThreeLine: '${r['note'] ?? ''}'.isNotEmpty,
                    trailing: PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == 'edit') _edit(context, r, reload);
                        if (v == 'delete') _delete(context, r, reload);
                        if (v == 'toggle') {
                          final nextActive = r['active'] == false;
                          runAdminBackgroundOp(
                            appState,
                            title: nextActive ? '上架商品' : '下架商品',
                            slipText: formatAdminOpSlip(
                              title: nextActive ? '上架商品' : '下架商品',
                              fields: {'编号': '${r['code'] ?? r['id']}', '名称': '${r['name'] ?? ''}'},
                            ),
                            run: () => appState.client.menuItemUpdate({
                              'code': r['code'] ?? r['id'],
                              'name': r['name'],
                              'active': nextActive,
                            }),
                            onSuccess: reload,
                          );
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'edit', child: Text('编辑')),
                        PopupMenuItem(value: 'toggle', child: Text(off ? '上架' : '下架')),
                        const PopupMenuItem(value: 'delete', child: Text('软删')),
                      ],
                    ),
                  );
                },
              ),
            Positioned(
              right: 16,
              bottom: 16,
              child: FloatingActionButton(
                onPressed: () => _edit(context, null, reload),
                child: const Icon(Icons.add),
              ),
            ),
          ],
        );
      },
    );
  }
}

class MenuImagesPage extends StatefulWidget {
  const MenuImagesPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<MenuImagesPage> createState() => _MenuImagesPageState();
}

class _MenuImagesPageState extends State<MenuImagesPage> {
  bool _busy = false;
  static const _maxBatchBytes = 200 * 1024;

  Future<void> _upload(Map<String, dynamic> r, VoidCallback reload) async {
    final code = '${r['code'] ?? ''}'.trim();
    if (code.isEmpty) return;
    const type = XTypeGroup(label: 'images', extensions: ['jpg', 'jpeg', 'png', 'webp', 'gif']);
    final file = await openFile(acceptedTypeGroups: const [type]);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final mime = file.mimeType ?? 'image/jpeg';
    final client = widget.appState.client;
    runAdminBackgroundOp(
      widget.appState,
      title: '上传菜图',
      slipText: formatAdminOpSlip(title: '上传菜图', fields: {'编号': code, '文件': file.name}),
      run: () => client.menuUploadImage(code: code, bytes: bytes, mime: mime),
      onSuccess: reload,
    );
  }

  Future<void> _uploadByCode(List<Map<String, dynamic>> rows, VoidCallback reload) async {
    const type = XTypeGroup(label: 'images', extensions: ['jpg', 'jpeg', 'png', 'webp', 'gif']);
    final files = await openFiles(acceptedTypeGroups: const [type]);
    if (files.isEmpty) return;
    final codes = {
      for (final r in rows) '${r['code'] ?? ''}'.trim().toLowerCase(),
    }..removeWhere((c) => c.isEmpty);
    final client = widget.appState.client;
    final ok = <String>[];
    final skipped = <String>[];
    setState(() => _busy = true);
    try {
      for (final file in files) {
        final name = file.name;
        final code = name.contains('.') ? name.substring(0, name.lastIndexOf('.')).trim().toLowerCase() : name.trim().toLowerCase();
        final bytes = await file.readAsBytes();
        if (bytes.length > _maxBatchBytes) {
          skipped.add('$name >200KB');
          continue;
        }
        if (!codes.contains(code)) {
          skipped.add('$name 对不上编号');
          continue;
        }
        try {
          await client.menuUploadImage(
            code: code,
            bytes: bytes,
            mime: file.mimeType ?? 'image/jpeg',
            maxBytes: _maxBatchBytes,
          );
          ok.add(code);
        } catch (err) {
          skipped.add('$name $err');
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('上传 ${ok.length} 张${skipped.isEmpty ? '' : '；跳过：${skipped.join('；')}'}')),
    );
    reload();
  }

  @override
  Widget build(BuildContext context) {
    return _MenuPgLoader(
      appState: widget.appState,
      builder: (context, body, reload) {
        final rows = _list(body, 'items').where((r) => r['deleted'] != true).toList(growable: false);
        final missing = rows.where((r) => '${r['image_url'] ?? r['imageUrl'] ?? ''}'.trim().isEmpty).length;
        if (rows.isEmpty) {
          return ListView(children: [SizedBox(height: 120), Center(child: Text(widget.appState.t('noData')))]);
        }
        return ListView.separated(
          itemCount: rows.length + 1,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, i) {
            if (i == 0) {
              return ListTile(
                leading: const Icon(Icons.image_outlined),
                title: Text('${widget.appState.t('imageMissing')} $missing / ${rows.length}'),
                subtitle: const Text('单张点右侧上传。或按编号多选已压缩图（默认 ≤200KB，文件名=编号）。改完请推 Sheet。'),
                trailing: _busy
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                    : IconButton(
                        tooltip: '按编号多选上传 ≤200KB',
                        onPressed: () => _uploadByCode(rows, reload),
                        icon: const Icon(Icons.drive_folder_upload_outlined),
                      ),
              );
            }
            final r = rows[i - 1];
            final url = '${r['image_url'] ?? r['imageUrl'] ?? ''}'.trim();
            return ListTile(
              leading: _MenuThumb(url: url),
              title: Text('${r['code'] ?? ''} · ${r['name'] ?? ''}'),
              subtitle: Text(
                url.isEmpty ? widget.appState.t('noImageUrl') : url,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: IconButton(
                tooltip: widget.appState.t('pickImage'),
                icon: const Icon(Icons.upload_file_outlined),
                onPressed: _busy ? null : () => _upload(r, reload),
              ),
              onTap: () async {
                await pushLiveOp(
                  context,
                  appState: widget.appState,
                  title: '改图片 URL',
                  description: '直接写 PG imageUrl。保存后请推送到 Sheet。',
                  submitLabel: widget.appState.t('save'),
                  fields: [
                    FormFieldSpec(id: 'code', label: '编号', initial: '${r['code'] ?? ''}', requiredField: true),
                    FormFieldSpec(id: 'imageUrl', label: 'imageUrl', initial: url),
                  ],
                  onSubmit: (v) => widget.appState.client.menuItemUpdate({
                    'code': v['code'],
                    'name': r['name'],
                    'imageUrl': v['imageUrl'] ?? '',
                  }),
                );
                reload();
              },
            );
          },
        );
      },
    );
  }
}

class _MenuThumb extends StatelessWidget {
  const _MenuThumb({required this.url});
  final String url;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return const Icon(Icons.hide_image_outlined, color: Colors.orange);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Image.network(
        url,
        width: 48,
        height: 48,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const SizedBox(
          width: 48,
          height: 48,
          child: Icon(Icons.broken_image_outlined),
        ),
      ),
    );
  }
}

class MenuSyncPage extends StatefulWidget {
  const MenuSyncPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<MenuSyncPage> createState() => _MenuSyncPageState();
}

class _MenuSyncPageState extends State<MenuSyncPage> {
  String? _message;
  bool _ok = false;
  bool _busy = false;

  Future<void> _run(String label, Future<Map<String, dynamic>> Function() fn) async {
    setState(() => _message = null);
    runAdminBackgroundOp(
      widget.appState,
      title: label,
      slipText: formatAdminOpSlip(title: label),
      run: () async {
        final out = await fn();
        if (mounted) {
          setState(() {
            _ok = true;
            _message = '$label 完成：$out';
          });
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSuper = widget.appState.identity?.isSuper == true;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const ListTile(
          leading: Icon(Icons.info_outline),
          title: Text('菜单真源在服务器 PG'),
          subtitle: Text('改菜单后会自动推送到 Sheet；商户 App 点「同步菜单」即可看到。下方按钮可手动重推。'),
        ),
        const SizedBox(height: 8),
        if (isSuper) ...[
          FilledButton(
            onPressed: _busy ? null : () => _run('灌入种子菜单', () => widget.appState.client.menuSeed(replace: true)),
            child: const Text('超管：灌入 4.0 种子菜单（覆盖 PG）'),
          ),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: _busy ? null : () => _run('从 Sheet 导入 PG', () => widget.appState.client.menuSeedFromSheet(replace: true)),
            child: const Text('超管：从 Sheet 导入到 PG（覆盖）'),
          ),
          const SizedBox(height: 8),
        ],
        FilledButton(
          onPressed: _busy ? null : () => _run('推送到 Sheet', () => widget.appState.client.menuPush()),
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('手动重推到 Sheet'),
        ),
        if (_message != null) ...[
          const SizedBox(height: 16),
          Text(_message!, style: TextStyle(color: _ok ? Colors.green.shade800 : Colors.red.shade800)),
        ],
      ],
    );
  }
}
