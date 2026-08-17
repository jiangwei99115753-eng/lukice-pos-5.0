import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sliding_up_panel/sliding_up_panel.dart';

import '../../../core/constants/app_support.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/services/menu/menu_code_prefix.dart';
import '../../../core/services/menu/menu_localized_text.dart';
import '../../../core/services/menu/restaurant_dish_kind.dart';
import '../../../core/services/sales/lak_amount_input.dart';
import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_sizes.dart';
import '../../../domain/entities/open_order_entity.dart';
import '../../../domain/entities/product_entity.dart';
import '../../providers/auth/auth_notifier.dart';
import '../../providers/locale/locale_notifier.dart';
import '../../providers/menu/menu_notifier.dart';
import '../../providers/printer/printer_notifier.dart';
import '../../providers/restaurant/restaurant_floor_notifier.dart';
import '../../providers/restaurant/restaurant_floor_state.dart';
import '../../widgets/product_image.dart';
import '../pos/components/checkout_dialog.dart';

class RestaurantFloorScreen extends ConsumerStatefulWidget {
  const RestaurantFloorScreen({super.key});

  @override
  ConsumerState<RestaurantFloorScreen> createState() => _RestaurantFloorScreenState();
}

class _RestaurantFloorScreenState extends ConsumerState<RestaurantFloorScreen> {
  bool _chromeVisible = true;

  void _setChromeVisible(bool visible) {
    if (_chromeVisible == visible) return;
    setState(() => _chromeVisible = visible);
  }

  bool _onMenuScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    if (notification is ScrollUpdateNotification) {
      final delta = notification.scrollDelta ?? 0;
      if (notification.metrics.pixels <= 0) {
        _setChromeVisible(true);
      } else if (delta > 2) {
        _setChromeVisible(false);
      } else if (delta < -2) {
        _setChromeVisible(true);
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(restaurantFloorProvider);
    final notifier = ref.read(restaurantFloorProvider.notifier);
    final menuState = ref.watch(menuNotifierProvider);
    final s = ref.watch(appStringsProvider);
    final menu = menuState.menu;
    final products = menu == null
        ? const <ProductEntity>[]
        : MenuCodePrefix.restaurantCatalog(menu).sellableProducts;
    final active = state.activeOrder;
    final draftName = state.draftTableName;
    final compact = AppSizes.isCompact(context);
    final onMenu = state.tab == RestaurantWorkspaceTab.menu;
    // 菜单页：下滑收起顶部；其他页始终展开
    final showChrome = !onMenu || _chromeVisible || !compact;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          compact ? AppSizes.paddingSmall : AppSizes.padding,
          compact ? 4 : AppSizes.padding,
          compact ? AppSizes.paddingSmall : AppSizes.padding,
          compact ? AppSizes.paddingSmall : AppSizes.padding,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRect(
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.bottomCenter,
                heightFactor: showChrome ? 1 : 0,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _WorkspaceTabs(
                      tab: state.tab,
                      activeTableName: onMenu ? null : (active?.tableName ?? draftName),
                      stagingCount: onMenu ? 0 : state.stagingItems.length,
                      onSelect: (tab) {
                        _setChromeVisible(true);
                        notifier.setTab(tab);
                      },
                      labels: (
                        menu: s.restTabMenu,
                        idle: s.restTabIdle,
                        busy: s.restTabBusy,
                        checkout: s.restTabCheckout,
                        staging: s.staging,
                      ),
                    ),
                    if (state.error != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        state.error!,
                        style: TextStyle(color: Theme.of(context).colorScheme.error),
                      ),
                    ],
                    if (!onMenu &&
                        (active != null || draftName != null || state.stagingItems.isNotEmpty)) ...[
                      const SizedBox(height: 4),
                      Text(
                        active != null
                            ? '${s.currentTable}: ${active.tableName} · ${active.subtotal.toStringAsFixed(0)}'
                            : draftName != null
                                ? '${s.currentTable}: $draftName · ${s.noItemsYet}'
                                : '${s.staging} · ${state.stagingSubtotal.toStringAsFixed(0)} (${s.pickIdleToOpen})',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                    const SizedBox(height: 4),
                  ],
                ),
              ),
            ),
            Expanded(
              child: state.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : switch (state.tab) {
                      RestaurantWorkspaceTab.menu => _MenuPane(
                          products: products,
                          state: state,
                          onAdd: (p) => notifier.addProduct(p),
                          chromeVisible: showChrome,
                          onScrollNotification: _onMenuScroll,
                          onRevealChrome: () => _setChromeVisible(true),
                        ),
                      RestaurantWorkspaceTab.idleTables => _TableGrid(
                          tables: state.idleTables,
                          openByTable: state.openByTable,
                          busy: state.isBusy,
                          emptyLabel: s.noIdleTables,
                          onTap: (table) => notifier.openOrEnterTable(
                            tableName: table.name,
                            tableId: table.id,
                          ),
                          addTableLabel: s.addTable,
                          renameTooltip: s.renameTable,
                          onAddTable: () => _addTable(context, ref),
                          onRename: (table) => _renameTable(context, ref, table),
                        ),
                      RestaurantWorkspaceTab.busyTables => _TableGrid(
                          tables: state.busyTables,
                          openByTable: state.openByTable,
                          busy: state.isBusy,
                          emptyLabel: s.noBusyTables,
                          onTap: (table) {
                            final order = state.openByTable[table.name];
                            if (order != null) {
                              notifier.setActiveOrder(order.id);
                            }
                          },
                          addTableLabel: s.addTable,
                          renameTooltip: s.renameTable,
                          settleTooltip: s.restTabCheckout,
                          transferTooltip: s.transferTable,
                          onAddTable: () => _addTable(context, ref),
                          onRename: (table) => _renameTable(context, ref, table),
                          onSettle: (table) {
                            final order = state.openByTable[table.name];
                            if (order != null) {
                              notifier.setActiveOrder(
                                order.id,
                                tab: RestaurantWorkspaceTab.checkout,
                              );
                            }
                          },
                          onTransfer: (table) => _transferTable(context, ref, table),
                        ),
                      RestaurantWorkspaceTab.checkout => _CheckoutPane(
                          state: state,
                          onPay: () => _checkout(context, ref),
                          onNeedTable: () => notifier.setTab(RestaurantWorkspaceTab.busyTables),
                          onCancelTable: () => _cancelTable(context, ref),
                          pickOccupiedLabel: s.pickOccupiedToSettle,
                          busyTabLabel: s.restTabBusy,
                          cancelTableLabel: s.cancelTable,
                          payLabel: s.pay,
                        ),
                    },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addTable(BuildContext context, WidgetRef ref) async {
    final s = ref.read(appStringsProvider);
    final name = await _promptTableName(
      context,
      ref,
      title: s.addTable,
      hint: s.tableNameHint,
    );
    if (name == null || name.isEmpty || !context.mounted) {
      return;
    }
    final ok = await ref.read(restaurantFloorProvider.notifier).addTable(name);
    if (!ok && context.mounted) {
      final err = ref.read(restaurantFloorProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err ?? s.addTable)),
      );
    }
  }

  Future<void> _renameTable(
    BuildContext context,
    WidgetRef ref,
    RestaurantTableEntity table,
  ) async {
    final s = ref.read(appStringsProvider);
    final name = await _promptTableName(
      context,
      ref,
      title: s.renameTable,
      hint: s.tableNameHint,
      initial: table.name,
    );
    if (name == null || name.isEmpty || name == table.name || !context.mounted) {
      return;
    }
    final ok = await ref.read(restaurantFloorProvider.notifier).renameTable(
          tableId: table.id,
          newName: name,
        );
    if (!ok && context.mounted) {
      final err = ref.read(restaurantFloorProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err ?? s.renameTable)),
      );
    }
  }

  Future<String?> _promptTableName(
    BuildContext context,
    WidgetRef ref, {
    required String title,
    required String hint,
    String initial = '',
  }) async {
    final controller = TextEditingController(text: initial);
    final s = ref.read(appStringsProvider);
    return showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: title,
              hintText: hint,
            ),
            onSubmitted: (value) => Navigator.pop(context, value.trim()),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(s.cancel)),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: Text(s.save),
            ),
          ],
        );
      },
    );
  }

  Future<void> _transferTable(
    BuildContext context,
    WidgetRef ref,
    RestaurantTableEntity fromTable,
  ) async {
    final s = ref.read(appStringsProvider);
    final state = ref.read(restaurantFloorProvider);
    final order = state.openByTable[fromTable.name];
    if (order == null) {
      return;
    }
    ref.read(restaurantFloorProvider.notifier).setActiveOrder(order.id, tab: state.tab);
    final idle = state.idleTables;
    if (idle.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.noIdleTableToTransfer)),
      );
      return;
    }
    final target = await showDialog<RestaurantTableEntity>(
      context: context,
      builder: (context) {
        return SimpleDialog(
          title: Text(s.transferTableTitle(fromTable.name)),
          children: [
            for (final table in idle)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, table),
                child: Text(table.name),
              ),
          ],
        );
      },
    );
    if (target == null || !context.mounted) {
      return;
    }
    final ok = await ref.read(restaurantFloorProvider.notifier).transferActiveOrder(
          newTableName: target.name,
          newTableId: target.id,
        );
    if (ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.movedToTable(target.name))),
      );
    }
  }

  Future<void> _cancelTable(BuildContext context, WidgetRef ref) async {
    final s = ref.read(appStringsProvider);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.cancelTableConfirmTitle),
        content: Text(s.cancelTableConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.keep)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(s.cancelTable)),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(restaurantFloorProvider.notifier).cancelActiveOrder();
    }
  }

  Future<void> _checkout(BuildContext context, WidgetRef ref) async {
    final state = ref.read(restaurantFloorProvider);
    final order = state.activeOrder;
    if (order == null || order.items.isEmpty) {
      return;
    }
    final notifier = ref.read(restaurantFloorProvider.notifier);
    final request = await CheckoutDialog.show(
      context,
      subtotal: order.subtotal,
    );
    if (request == null || !context.mounted) {
      return;
    }
    final ok = await notifier.closeActiveOrder(
      discountType: request.discountType,
      discountValue: request.discountValue,
      paymentMethod: request.paymentMethod,
      receivedAmount: request.receivedAmount,
      vipNumber: request.vipNumber,
      note: request.note,
    );
    if (!ok && context.mounted) {
      final err = ref.read(restaurantFloorProvider).error;
      if (err != null && err.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      }
    }
  }
}

class _WorkspaceTabs extends StatelessWidget {
  final RestaurantWorkspaceTab tab;
  final String? activeTableName;
  final int stagingCount;
  final ValueChanged<RestaurantWorkspaceTab> onSelect;
  final ({String menu, String idle, String busy, String checkout, String staging}) labels;

  const _WorkspaceTabs({
    required this.tab,
    required this.activeTableName,
    required this.stagingCount,
    required this.onSelect,
    required this.labels,
  });

  @override
  Widget build(BuildContext context) {
    final entries = <(RestaurantWorkspaceTab, String)>[
      (RestaurantWorkspaceTab.menu, labels.menu),
      (RestaurantWorkspaceTab.idleTables, labels.idle),
      (RestaurantWorkspaceTab.busyTables, labels.busy),
      (RestaurantWorkspaceTab.checkout, labels.checkout),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final entry in entries)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(entry.$2, style: const TextStyle(fontSize: 13)),
                selected: tab == entry.$1,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onSelected: (_) => onSelect(entry.$1),
              ),
            ),
          if (activeTableName != null)
            Padding(
              padding: const EdgeInsets.only(left: 2),
              child: Chip(
                label: Text('T$activeTableName', style: const TextStyle(fontSize: 12)),
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: EdgeInsets.zero,
              ),
            ),
          if (stagingCount > 0)
            Padding(
              padding: const EdgeInsets.only(left: 2),
              child: Chip(
                label: Text('${labels.staging} $stagingCount', style: const TextStyle(fontSize: 12)),
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: EdgeInsets.zero,
              ),
            ),
        ],
      ),
    );
  }
}

class _MenuPane extends ConsumerStatefulWidget {
  final List<ProductEntity> products;
  final RestaurantFloorState state;
  final ValueChanged<ProductEntity> onAdd;
  final bool chromeVisible;
  final bool Function(ScrollNotification notification)? onScrollNotification;
  final VoidCallback? onRevealChrome;

  const _MenuPane({
    required this.products,
    required this.state,
    required this.onAdd,
    this.chromeVisible = true,
    this.onScrollNotification,
    this.onRevealChrome,
  });

  @override
  ConsumerState<_MenuPane> createState() => _MenuPaneState();
}

class _MenuPaneState extends ConsumerState<_MenuPane> {
  final _panelController = PanelController();

  @override
  Widget build(BuildContext context) {
    final compact = AppSizes.isCompact(context);

    if (!compact) {
      final side = widget.state.activeOrder != null
          ? _ActiveOrderTicket(state: widget.state)
          : _StagingPanel(state: widget.state);
      return Row(
        children: [
          Expanded(
            flex: 3,
            child: _ProductSections(
              products: widget.products,
              soldByProductId: widget.state.soldByProductId,
              busy: widget.state.isBusy,
              onAdd: widget.onAdd,
              chromeVisible: true,
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(flex: 2, child: side),
        ],
      );
    }

    const minCartHeight = 72.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final paneHeight = constraints.maxHeight;
        final maxCartHeight = (paneHeight * 0.78).clamp(minCartHeight + 80, paneHeight);

        return SlidingUpPanel(
          controller: _panelController,
          minHeight: minCartHeight,
          maxHeight: maxCartHeight,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(AppSizes.radius * 1.5)),
          boxShadow: const [],
          color: Colors.transparent,
          panelBuilder: (scrollController) => _RestaurantCartSheet(
            scrollController: scrollController,
            state: widget.state,
            panelController: _panelController,
          ),
          body: _ProductSections(
            products: widget.products,
            soldByProductId: widget.state.soldByProductId,
            busy: widget.state.isBusy,
            onAdd: widget.onAdd,
            bottomPadding: minCartHeight + AppSizes.padding,
            chromeVisible: widget.chromeVisible,
            onScrollNotification: widget.onScrollNotification,
            onRevealChrome: widget.onRevealChrome,
          ),
        );
      },
    );
  }
}

class _CheckoutPane extends ConsumerWidget {
  final RestaurantFloorState state;
  final VoidCallback onPay;
  final VoidCallback onNeedTable;
  final VoidCallback onCancelTable;
  final String pickOccupiedLabel;
  final String busyTabLabel;
  final String cancelTableLabel;
  final String payLabel;

  const _CheckoutPane({
    required this.state,
    required this.onPay,
    required this.onNeedTable,
    required this.onCancelTable,
    required this.pickOccupiedLabel,
    required this.busyTabLabel,
    required this.cancelTableLabel,
    required this.payLabel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final order = state.activeOrder;
    if (order == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(pickOccupiedLabel),
            const SizedBox(height: 12),
            FilledButton(onPressed: onNeedTable, child: Text(busyTabLabel)),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          s.tableLabel(order.tableName),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Expanded(child: _ActiveOrderTicket(state: state, showActions: true)),
        const SizedBox(height: 8),
        Row(
          children: [
            TextButton(onPressed: state.isBusy ? null : onCancelTable, child: Text(cancelTableLabel)),
            const Spacer(),
            FilledButton(
              onPressed: state.isBusy || order.items.isEmpty ? null : onPay,
              child: Text('$payLabel ${order.subtotal.toStringAsFixed(0)}'),
            ),
          ],
        ),
      ],
    );
  }
}

class _ProductSections extends ConsumerStatefulWidget {
  final List<ProductEntity> products;
  final Map<String, double> soldByProductId;
  final bool busy;
  final ValueChanged<ProductEntity> onAdd;
  final double bottomPadding;
  final bool chromeVisible;
  final bool Function(ScrollNotification notification)? onScrollNotification;
  final VoidCallback? onRevealChrome;

  const _ProductSections({
    required this.products,
    required this.soldByProductId,
    required this.busy,
    required this.onAdd,
    this.bottomPadding = 0,
    this.chromeVisible = true,
    this.onScrollNotification,
    this.onRevealChrome,
  });

  @override
  ConsumerState<_ProductSections> createState() => _ProductSectionsState();
}

class _ProductSectionsState extends ConsumerState<_ProductSections> {
  RestaurantDishKind? _kind;
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  RestaurantDishKind _classify(ProductEntity p) {
    return RestaurantDishKindClassifier.classify(
      productId: p.id,
      name: p.name,
      note: p.note,
      categoryId: p.categoryId,
    );
  }

  List<ProductEntity> _sorted(Iterable<ProductEntity> source) {
    final list = source.toList();
    list.sort((a, b) {
      final soldA = widget.soldByProductId[a.id] ?? 0;
      final soldB = widget.soldByProductId[b.id] ?? 0;
      final bySold = soldB.compareTo(soldA);
      if (bySold != 0) {
        return bySold;
      }
      final byOrder = a.sortOrder.compareTo(b.sortOrder);
      if (byOrder != 0) {
        return byOrder;
      }
      return a.name.compareTo(b.name);
    });
    return list;
  }

  bool _matches(ProductEntity product, String q) {
    if (q.isEmpty) return true;
    final sku = (product.sku ?? '').toLowerCase();
    final id = product.id.toLowerCase();
    return MenuLocalizedText.searchBlob(product.name).contains(q) ||
        sku.contains(q) ||
        id.contains(q);
  }

  void _onSearchChanged(String value) {
    final q = value.trim();
    setState(() => _query = q.toLowerCase());

    if (q.isEmpty) return;
    final exact = widget.products
        .where((p) => (p.sku ?? '').toLowerCase() == q.toLowerCase())
        .toList(growable: false);
    if (exact.length == 1 && !widget.busy) {
      widget.onAdd(exact.first);
      _searchController.clear();
      setState(() => _query = '');
    }
  }

  String _kindLabel(AppStrings s, RestaurantDishKind kind) {
    switch (kind) {
      case RestaurantDishKind.dish:
        return s.dishKindDish;
      case RestaurantDishKind.soup:
        return s.dishKindSoup;
      case RestaurantDishKind.staple:
        return s.dishKindStaple;
      case RestaurantDishKind.dessert:
        return s.dishKindDessert;
      case RestaurantDishKind.fruitJuice:
        return s.dishKindFruitJuice;
      case RestaurantDishKind.drink:
        return s.dishKindDrink;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);

    if (widget.products.isEmpty) {
      final session = ref.watch(authNotifierProvider).session;
      final contact = AppSupport.contactDisplay(session?.supportWhatsapp);
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.padding),
          child: Text(
            '${s.syncMenuHint}\n$contact',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final byKind = <RestaurantDishKind, List<ProductEntity>>{};
    for (final p in widget.products) {
      final k = _classify(p);
      (byKind[k] ??= []).add(p);
    }
    for (final e in byKind.entries) {
      byKind[e.key] = _sorted(e.value);
    }

    const order = RestaurantDishKind.values;
    final kindChips = <({RestaurantDishKind kind, int count})>[
      for (final k in order)
        if ((byKind[k]?.length ?? 0) > 0) (kind: k, count: byKind[k]!.length),
    ];

    final selectedKind = () {
      if (_kind != null && (byKind[_kind]?.isNotEmpty ?? false)) {
        return _kind!;
      }
      return kindChips.isEmpty ? RestaurantDishKind.dish : kindChips.first.kind;
    }();

    final searching = _query.isNotEmpty;
    final shown = searching
        ? _sorted(widget.products.where((p) => _matches(p, _query)))
        : (byKind[selectedKind] ?? const <ProductEntity>[]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRect(
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.bottomCenter,
            heightFactor: widget.chromeVisible ? 1 : 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    onTap: widget.onRevealChrome,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: s.searchNameSku,
                      prefixIcon: const Icon(Icons.search, size: 20),
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: s.clear,
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.clear, size: 18),
                            ),
                    ),
                  ),
                ),
                if (!searching && kindChips.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (var i = 0; i < kindChips.length; i++) ...[
                            if (i > 0) const SizedBox(width: 6),
                            ChoiceChip(
                              label: Text(
                                '${_kindLabel(s, kindChips[i].kind)} (${kindChips[i].count})',
                                style: const TextStyle(fontSize: 12),
                              ),
                              selected: selectedKind == kindChips[i].kind,
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              onSelected: (_) => setState(() => _kind = kindChips[i].kind),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (shown.isEmpty)
          Expanded(
            child: Center(
              child: Text(s.noItemsYet),
            ),
          )
        else
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: widget.onScrollNotification,
              child: GridView.builder(
                padding: EdgeInsets.fromLTRB(4, 0, 4, 8 + widget.bottomPadding),
                gridDelegate: SoftGridDelegate.restaurant(context),
                itemCount: shown.length,
                itemBuilder: (context, index) {
                  final product = shown[index];
                  return _RestaurantProductCard(
                    product: product,
                    busy: widget.busy,
                    onAdd: () => widget.onAdd(product),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

/// Taller cards so product photos dominate; slightly denser text.
abstract final class SoftGridDelegate {
  static SoftiverGridDelegate restaurant(BuildContext context) {
    final compact = AppSizes.isCompact(context);
    return SoftiverGridDelegate(
      maxCrossAxisExtent: compact ? 148 : 168,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      // Lower ratio = taller cell (more room for image).
      childAspectRatio: compact ? 0.72 : 0.68,
    );
  }
}

typedef SoftiverGridDelegate = SliverGridDelegateWithMaxCrossAxisExtent;

class _RestaurantProductCard extends ConsumerWidget {
  final ProductEntity product;
  final bool busy;
  final VoidCallback onAdd;

  const _RestaurantProductCard({
    required this.product,
    required this.busy,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDrink = product.id.toLowerCase().startsWith('j');
    final icon = isDrink ? Icons.local_bar_outlined : Icons.restaurant_outlined;
    final displayName =
        MenuLocalizedText.resolve(product.name, ref.watch(menuLocaleProvider));

    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(AppSizes.radius),
      child: InkWell(
        onTap: busy ? null : onAdd,
        borderRadius: BorderRadius.circular(AppSizes.radius),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radius),
            border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 5,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.brand.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: product.imageUrl != null && product.imageUrl!.trim().isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: ProductImage(
                              imageUrl: product.imageUrl,
                              placeholderIcon: icon,
                              iconSize: 40,
                            ),
                          )
                        : Icon(icon, size: 40, color: AppColors.brand),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 11, height: 1.15),
                ),
                const SizedBox(height: 2),
                Text(
                  product.effectivePrice.toStringAsFixed(0),
                  style: const TextStyle(
                    color: AppColors.brand,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact staging / active-order cart — same pull-up scale as travel POS cart.
class _RestaurantCartSheet extends ConsumerWidget {
  final ScrollController scrollController;
  final RestaurantFloorState state;
  final PanelController panelController;

  const _RestaurantCartSheet({
    required this.scrollController,
    required this.state,
    required this.panelController,
  });

  static const _cartInk = Color(0xFF1A4D8C);
  static const _cartSoftBg = Color(0xF2FFF4EB);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final menuLocale = ref.watch(menuLocaleProvider);
    final notifier = ref.read(restaurantFloorProvider.notifier);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final isOpen = panelController.isAttached && panelController.isPanelOpen;
    final order = state.activeOrder;
    final draft = state.draftTableName;
    final staging = state.stagingItems;
    final usingOrder = order != null;

    final count = usingOrder
        ? order.items.fold<int>(0, (n, i) => n + i.quantity.round())
        : staging.fold<int>(0, (n, i) => n + i.quantity.round());
    final subtotal = usingOrder ? order.subtotal : state.stagingSubtotal;
    final title = usingOrder
        ? s.tableLabel(order.tableName)
        : (draft != null ? '${s.currentTable}: $draft' : s.stagingCart);
    final lastNameRaw = usingOrder
        ? (order.items.isEmpty ? null : order.items.last.productName)
        : (staging.isEmpty ? null : staging.last.product.name);
    final lastName = lastNameRaw == null
        ? null
        : MenuLocalizedText.resolve(lastNameRaw, menuLocale);
    final lastQty = usingOrder
        ? (order.items.isEmpty ? 0 : order.items.last.quantity.round())
        : (staging.isEmpty ? 0 : staging.last.quantity.round());

    void togglePanel() {
      if (!panelController.isAttached) return;
      if (panelController.isPanelOpen) {
        panelController.close();
      } else {
        panelController.open();
      }
    }

    void decreaseLast() {
      if (usingOrder) {
        if (order.items.isEmpty || state.isBusy) return;
        final item = order.items.last;
        notifier.setQuantity(item.id, item.quantity - 1);
      } else {
        if (staging.isEmpty) return;
        final item = staging.last;
        notifier.setStagingQuantity(item.product.id, item.quantity - 1);
      }
    }

    void increaseLast() {
      if (usingOrder) {
        if (order.items.isEmpty || state.isBusy) return;
        final item = order.items.last;
        notifier.setQuantity(item.id, item.quantity + 1);
      } else {
        if (staging.isEmpty) return;
        final item = staging.last;
        notifier.setStagingQuantity(item.product.id, item.quantity + 1);
      }
    }

    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
            child: Column(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: togglePanel,
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 6),
                    decoration: BoxDecoration(
                      color: AppColors.brand.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: _cartSoftBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.brand.withValues(alpha: 0.35)),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.charcoal.withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 6, 6, 6),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor:
                              count > 0 ? AppColors.brand : AppColors.charcoal.withValues(alpha: 0.35),
                          foregroundColor: Colors.white,
                          child: Text(
                            count > 99 ? '99+' : '$count',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: togglePanel,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  count == 0 ? title : LakAmountInput.formatLak(subtotal),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                    color: AppColors.brand,
                                  ),
                                ),
                                Text(
                                  count == 0
                                      ? (draft != null ? s.noItemsYet : s.stagingHint)
                                      : (isOpen
                                          ? s.tapToCollapse
                                          : (lastName == null
                                              ? s.itemsPullUp(count)
                                              : '$lastName · ${s.pullUp}')),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: _cartInk,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        _RestQtyButton(
                          icon: Icons.remove,
                          enabled: count > 0 && !state.isBusy,
                          onPressed: count > 0 && !state.isBusy ? decreaseLast : null,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            '$lastQty',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                              color: _cartInk,
                            ),
                          ),
                        ),
                        _RestQtyButton(
                          icon: Icons.add,
                          enabled: count > 0 && !state.isBusy,
                          onPressed: count > 0 && !state.isBusy ? increaseLast : null,
                        ),
                        if (!usingOrder && count > 0) ...[
                          const SizedBox(width: 6),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.brand,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                              minimumSize: const Size(0, 36),
                            ),
                            onPressed: () {
                              notifier.setTab(RestaurantWorkspaceTab.idleTables);
                            },
                            child: Text(
                              s.openIdleTable,
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                            ),
                          ),
                        ],
                        if (usingOrder &&
                            order.pendingKitchenCount > 0 &&
                            ref.watch(printerNotifierProvider).kitchenPrinter != null) ...[
                          const SizedBox(width: 6),
                          FilledButton.tonal(
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                              minimumSize: const Size(0, 36),
                            ),
                            onPressed: state.isSendingKitchen
                                ? null
                                : () async {
                                    final ok = await notifier.sendToKitchen();
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          ok
                                              ? s.sendKitchen
                                              : (ref.read(restaurantFloorProvider).error ?? s.sendKitchen),
                                        ),
                                      ),
                                    );
                                  },
                            child: state.isSendingKitchen
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : Text(s.sendKitchen, style: const TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: _cartSoftBg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: count == 0
                ? ListView(
                    controller: scrollController,
                    padding: EdgeInsets.only(bottom: bottom + AppSizes.padding),
                    children: [
                      const SizedBox(height: 24),
                      Center(
                        child: Text(
                          draft != null ? s.noItemsYet : s.stagingHint,
                          style: const TextStyle(fontWeight: FontWeight.w800, color: _cartInk),
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    controller: scrollController,
                    padding: EdgeInsets.fromLTRB(
                      AppSizes.padding,
                      AppSizes.paddingSmall,
                      AppSizes.padding,
                      bottom + AppSizes.padding,
                    ),
                    itemCount: usingOrder ? order.items.length : staging.length,
                    separatorBuilder: (_, __) => Divider(
                      height: 1,
                      color: AppColors.brand.withValues(alpha: 0.2),
                    ),
                    itemBuilder: (context, index) {
                      if (usingOrder) {
                        final item = order.items[index];
                        return _RestCartLine(
                          name: MenuLocalizedText.resolve(item.productName, menuLocale),
                          total: item.lineTotal,
                          quantity: item.quantity,
                          busy: state.isBusy,
                          onDecrease: () => notifier.setQuantity(item.id, item.quantity - 1),
                          onIncrease: () => notifier.setQuantity(item.id, item.quantity + 1),
                          onRemove: () => notifier.setQuantity(item.id, 0),
                        );
                      }
                      final item = staging[index];
                      return _RestCartLine(
                        name: MenuLocalizedText.resolve(item.product.name, menuLocale),
                        total: item.total,
                        quantity: item.quantity,
                        busy: state.isBusy,
                        onDecrease: () =>
                            notifier.setStagingQuantity(item.product.id, item.quantity - 1),
                        onIncrease: () =>
                            notifier.setStagingQuantity(item.product.id, item.quantity + 1),
                        onRemove: () => notifier.setStagingQuantity(item.product.id, 0),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _RestQtyButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback? onPressed;

  const _RestQtyButton({
    required this.icon,
    required this.enabled,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30,
      height: 30,
      child: Material(
        color: enabled ? AppColors.brand.withValues(alpha: 0.18) : AppColors.charcoal.withValues(alpha: 0.08),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Icon(
            icon,
            size: 18,
            color: enabled ? AppColors.brand : AppColors.charcoal.withValues(alpha: 0.35),
          ),
        ),
      ),
    );
  }
}

class _RestCartLine extends StatelessWidget {
  final String name;
  final double total;
  final double quantity;
  final bool busy;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final VoidCallback onRemove;

  const _RestCartLine({
    required this.name,
    required this.total,
    required this.quantity,
    required this.busy,
    required this.onDecrease,
    required this.onIncrease,
    required this.onRemove,
  });

  static const _cartInk = Color(0xFF1A4D8C);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: _cartInk,
                  ),
                ),
                Text(
                  LakAmountInput.formatLak(total),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    color: AppColors.brand,
                  ),
                ),
              ],
            ),
          ),
          _RestQtyButton(icon: Icons.remove, enabled: !busy, onPressed: busy ? null : onDecrease),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '${quantity.round()}',
              style: const TextStyle(fontWeight: FontWeight.w900, color: _cartInk),
            ),
          ),
          _RestQtyButton(icon: Icons.add, enabled: !busy, onPressed: busy ? null : onIncrease),
          const SizedBox(width: 2),
          _RestQtyButton(icon: Icons.close, enabled: !busy, onPressed: busy ? null : onRemove),
        ],
      ),
    );
  }
}

class _StagingPanel extends ConsumerWidget {
  final RestaurantFloorState state;

  const _StagingPanel({required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(restaurantFloorProvider.notifier);
    final s = ref.watch(appStringsProvider);
    final menuLocale = ref.watch(menuLocaleProvider);
    final items = state.stagingItems;
    final draft = state.draftTableName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSizes.paddingSmall),
          child: Row(
            children: [
              Text(
                draft != null ? '${s.currentTable}: $draft' : s.stagingCart,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              if (items.isNotEmpty)
                TextButton(
                  onPressed: notifier.clearStaging,
                  child: Text(s.clear),
                ),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Text(
                    draft != null ? s.noItemsYet : s.stagingHint,
                  ),
                )
              : ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => Divider(
                    height: 1,
                    color: AppColors.brand.withValues(alpha: 0.2),
                  ),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return _RestCartLine(
                      name: MenuLocalizedText.resolve(item.product.name, menuLocale),
                      total: item.total,
                      quantity: item.quantity,
                      busy: state.isBusy,
                      onDecrease: () =>
                          notifier.setStagingQuantity(item.product.id, item.quantity - 1),
                      onIncrease: () =>
                          notifier.setStagingQuantity(item.product.id, item.quantity + 1),
                      onRemove: () => notifier.setStagingQuantity(item.product.id, 0),
                    );
                  },
                ),
        ),
        if (items.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(AppSizes.paddingSmall),
            child: FilledButton.tonal(
              onPressed: () => ref
                  .read(restaurantFloorProvider.notifier)
                  .setTab(RestaurantWorkspaceTab.idleTables),
              child: Text('${s.openIdleTable} · ${state.stagingSubtotal.toStringAsFixed(0)}'),
            ),
          ),
      ],
    );
  }
}

class _ActiveOrderTicket extends ConsumerWidget {
  final RestaurantFloorState state;
  final bool showActions;

  const _ActiveOrderTicket({
    required this.state,
    this.showActions = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = state.activeOrder;
    final s = ref.watch(appStringsProvider);
    final menuLocale = ref.watch(menuLocaleProvider);
    if (order == null) {
      return Center(child: Text(s.noItemsYet));
    }
    final notifier = ref.read(restaurantFloorProvider.notifier);
    final hasKitchenPrinter = ref.watch(printerNotifierProvider).kitchenPrinter != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSizes.paddingSmall),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${s.tableLabel(order.tableName)}'
                  '${order.pendingKitchenCount > 0 ? ' · ${s.pendingKitchen} ${order.pendingKitchenCount}' : ''}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              if (showActions && hasKitchenPrinter && order.pendingKitchenCount > 0)
                FilledButton.tonal(
                  onPressed: state.isSendingKitchen
                      ? null
                      : () async {
                          final ok = await notifier.sendToKitchen();
                          if (!context.mounted) {
                            return;
                          }
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? s.sendKitchen
                                    : (ref.read(restaurantFloorProvider).error ?? s.sendKitchen),
                              ),
                            ),
                          );
                        },
                  child: state.isSendingKitchen
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(s.sendKitchen),
                ),
            ],
          ),
        ),
        Expanded(
          child: order.items.isEmpty
              ? Center(child: Text(s.noItemsYet))
              : ListView.builder(
                  itemCount: order.items.length,
                  itemBuilder: (context, index) {
                    final item = order.items[index];
                    final pending = item.isPendingKitchen;
                    return ListTile(
                      title: Text(MenuLocalizedText.resolve(item.productName, menuLocale)),
                      subtitle: Text(
                        pending
                            ? '${item.lineTotal.toStringAsFixed(0)} · ${s.pendingKitchen}'
                            : '${item.lineTotal.toStringAsFixed(0)} · ${s.sentKitchen}',
                      ),
                      trailing: showActions
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  onPressed: state.isBusy
                                      ? null
                                      : () => notifier.setQuantity(item.id, item.quantity - 1),
                                  icon: const Icon(Icons.remove),
                                ),
                                Text(item.quantity.toStringAsFixed(0)),
                                IconButton(
                                  onPressed: state.isBusy
                                      ? null
                                      : () => notifier.setQuantity(item.id, item.quantity + 1),
                                  icon: const Icon(Icons.add),
                                ),
                                IconButton(
                                  onPressed: state.isBusy ? null : () => notifier.removeItem(item.id),
                                  icon: const Icon(Icons.delete_outline),
                                ),
                              ],
                            )
                          : Text(item.quantity.toStringAsFixed(0)),
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSizes.paddingSmall),
          child: Text(
            '${s.pay} ${order.subtotal.toStringAsFixed(0)}',
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _TableGrid extends ConsumerWidget {
  final List<RestaurantTableEntity> tables;
  final Map<String, OpenOrderEntity> openByTable;
  final bool busy;
  final String emptyLabel;
  final void Function(RestaurantTableEntity table) onTap;
  final VoidCallback? onAddTable;
  final void Function(RestaurantTableEntity table)? onRename;
  final void Function(RestaurantTableEntity table)? onTransfer;
  final void Function(RestaurantTableEntity table)? onSettle;
  final String addTableLabel;
  final String renameTooltip;
  final String settleTooltip;
  final String transferTooltip;

  const _TableGrid({
    required this.tables,
    required this.openByTable,
    required this.busy,
    required this.emptyLabel,
    required this.onTap,
    this.onAddTable,
    this.onRename,
    this.onTransfer,
    this.onSettle,
    this.addTableLabel = '',
    this.renameTooltip = '',
    this.settleTooltip = '',
    this.transferTooltip = '',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    if (tables.isEmpty && onAddTable == null) {
      return Center(child: Text(emptyLabel));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (onAddTable != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: busy ? null : onAddTable,
              icon: const Icon(Icons.add),
              label: Text(addTableLabel.isEmpty ? s.addTable : addTableLabel),
            ),
          ),
        Expanded(
          child: tables.isEmpty
              ? Center(child: Text(emptyLabel))
              : ListView.separated(
                  itemCount: tables.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final table = tables[index];
                    final order = openByTable[table.name];
                    final occupied = order != null;
                    final actions = <Widget>[
                      if (onRename != null)
                        IconButton(
                          tooltip: renameTooltip.isEmpty ? s.renameTable : renameTooltip,
                          onPressed: busy ? null : () => onRename!(table),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                      if (occupied && onSettle != null)
                        IconButton(
                          tooltip: settleTooltip.isEmpty ? s.restTabCheckout : settleTooltip,
                          onPressed: busy ? null : () => onSettle!(table),
                          icon: const Icon(Icons.payments_outlined),
                        ),
                      if (occupied && onTransfer != null)
                        IconButton(
                          tooltip: transferTooltip.isEmpty ? s.transferTable : transferTooltip,
                          onPressed: busy ? null : () => onTransfer!(table),
                          icon: const Icon(Icons.swap_horiz),
                        ),
                    ];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: occupied
                            ? AppColors.brand.withValues(alpha: 0.15)
                            : Theme.of(context).colorScheme.surfaceContainerHighest,
                        child: Icon(
                          occupied ? Icons.restaurant : Icons.table_restaurant_outlined,
                          color: occupied ? AppColors.brand : null,
                        ),
                      ),
                      title: Text(
                        table.name,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        occupied
                            ? '${order.subtotal.toStringAsFixed(0)} · ${s.itemsCount(order.itemCount)}'
                            : s.idle,
                      ),
                      trailing: actions.isNotEmpty
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: actions,
                            )
                          : const Icon(Icons.chevron_right),
                      onTap: busy ? null : () => onTap(table),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
