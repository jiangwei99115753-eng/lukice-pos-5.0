import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sliding_up_panel/sliding_up_panel.dart';

import '../../../app/di/app_providers.dart';
import '../../../core/constants/app_support.dart';
import '../../../core/errors/app_error_codes.dart';
import '../../../core/services/menu/menu_localized_text.dart';
import '../../../core/services/sales/lak_amount_input.dart';
import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_sizes.dart';
import '../../../domain/entities/cart_item_entity.dart';
import '../../../domain/entities/menu_snapshot_entity.dart';
import '../../../domain/entities/product_entity.dart';
import '../../providers/auth/auth_notifier.dart';
import '../../providers/locale/locale_notifier.dart';
import '../../providers/menu/menu_notifier.dart';
import '../../providers/menu/menu_state.dart';
import '../../providers/pos/pos_chrome_provider.dart';
import '../../providers/pos/pos_notifier.dart';
import '../../providers/pos/pos_state.dart';
import '../../providers/technician/technician_notifier.dart';
import '../../widgets/product_image.dart';
import 'components/checkout_dialog.dart';
import 'components/technician_select_dialog.dart';

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  final _panelController = PanelController();

  void _setChromeVisible(bool visible) {
    final notifier = ref.read(posChromeVisibleProvider.notifier);
    if (ref.read(posChromeVisibleProvider) != visible) {
      notifier.state = visible;
    }
  }

  bool _onProductScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) {
      return false;
    }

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

  Future<void> _handleProductTap(ProductEntity product) async {
    final notifier = ref.read(posNotifierProvider.notifier);
    final isMassage = product.id.toLowerCase().startsWith('p') ||
        product.categoryId.toLowerCase().startsWith('p');
    final techState = ref.read(technicianNotifierProvider);

    if (isMassage && techState.activeTechnicians.isNotEmpty) {
      final selected = await TechnicianSelectDialog.show(context, product: product);
      if (selected == null) {
        return;
      }
      notifier.addProduct(
        product,
        techNo: selected.techNo,
        techName: selected.techName,
        commissionAmount: selected.commissionAmount,
        serviceType: selected.serviceType,
      );
      return;
    }

    notifier.toggleProduct(product);
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authNotifierProvider.select((s) => s.session));
    final denyCode = session == null
        ? null
        : ref.watch(billingLocalGuardProvider).denyReason(session);
    if (denyCode != null) {
      final err = AppErrors.byCode(denyCode) ?? AppErrors.subscriptionExpired;
      final s = ref.watch(appStringsProvider);
      return SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.paddingLarge),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_clock_outlined, size: 48, color: Theme.of(context).colorScheme.error),
                const SizedBox(height: AppSizes.padding),
                Text(
                  AppErrors.warningOf(err),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSizes.paddingSmall),
                Text(
                  denyCode == AppErrors.billingClockTamper.code
                      ? err.meaning
                      : s.contactAdmin(AppSupport.contactDisplay(session?.supportWhatsapp)),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final menuState = ref.watch(menuNotifierProvider);
    final posState = ref.watch(posNotifierProvider);
    final posNotifier = ref.read(posNotifierProvider.notifier);
    final isCompact = AppSizes.isCompact(context);
    final chromeVisible = ref.watch(posChromeVisibleProvider);

    if (!isCompact) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.padding),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 3,
                child: _ProductPanel(
                  menuState: menuState,
                  posState: posState,
                  notifier: posNotifier,
                  onProductTap: _handleProductTap,
                ),
              ),
              const SizedBox(width: AppSizes.padding),
              Expanded(
                flex: 2,
                child: _CartPanel(
                  state: posState,
                  notifier: posNotifier,
                  onCheckout: () => _checkout(context, posState, posNotifier),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // P9 / small screen: transparent bar; pull up for cart details
    final screenHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final minCartHeight = 72.0 + (chromeVisible ? 0 : bottomInset);
    final maxCartHeight = screenHeight * 0.72;

    ref.listen(posNotifierProvider, (previous, next) {
      if (next.items.isEmpty && _panelController.isAttached && _panelController.isPanelOpen) {
        _panelController.close();
      }
    });

    return SafeArea(
      bottom: false,
      child: SlidingUpPanel(
        controller: _panelController,
        minHeight: minCartHeight,
        maxHeight: maxCartHeight,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppSizes.radius * 1.5)),
        boxShadow: const [],
        color: Colors.transparent,
        panelBuilder: (scrollController) => _CartSheet(
          scrollController: scrollController,
          state: posState,
          notifier: posNotifier,
          panelController: _panelController,
          onCheckout: () => _checkout(context, posState, posNotifier),
        ),
        body: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.paddingSmall,
            4,
            AppSizes.paddingSmall,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRect(
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  clipBehavior: Clip.hardEdge,
                  child: chromeVisible
                      ? _CompactTopBar(menuState: menuState)
                      : const SizedBox(width: double.infinity),
                ),
              ),
              Expanded(
                child: _ProductPanel(
                  menuState: menuState,
                  posState: posState,
                  notifier: posNotifier,
                  bottomPadding: minCartHeight + AppSizes.padding,
                  chromeVisible: chromeVisible,
                  onScrollNotification: _onProductScroll,
                  onProductTap: _handleProductTap,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _checkout(BuildContext context, PosState state, PosNotifier notifier) async {
    if (state.items.isEmpty || state.isCheckingOut) {
      return;
    }

    final request = await CheckoutDialog.show(
      context,
      subtotal: state.subtotal,
    );
    if (request == null) {
      return;
    }

    final completed = await notifier.checkout(
      discountType: request.discountType,
      discountValue: request.discountValue,
      paymentMethod: request.paymentMethod,
      receivedAmount: request.receivedAmount,
      vipNumber: request.vipNumber,
      note: request.note,
    );
    if (!context.mounted) {
      return;
    }

    if (completed) {
      // Desktop/wide layout never builds the SlidingUpPanel, so the controller
      // stays unattached and close() would assert.
      if (_panelController.isAttached) {
        _panelController.close();
      }
      ref.read(posChromeVisibleProvider.notifier).state = true;
    }
  }
}

class _CompactTopBar extends ConsumerWidget {
  final MenuState menuState;

  const _CompactTopBar({required this.menuState});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final hasMenu = menuState.menu != null;
    final color = hasMenu ? AppColors.success : Theme.of(context).colorScheme.outline;

    return SizedBox(
      height: 36,
      child: Row(
        children: [
          Icon(Icons.point_of_sale, size: 18, color: AppColors.brand),
          const SizedBox(width: 6),
          Text(
            s.navPos,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const Spacer(),
          if (menuState.isSyncing)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            IconButton(
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              tooltip: s.syncMenu,
              onPressed: ref.read(menuNotifierProvider.notifier).sync,
              icon: Icon(
                hasMenu ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
                size: 20,
                color: color,
              ),
            ),
        ],
      ),
    );
  }
}

class _ProductSearchBar extends ConsumerStatefulWidget {
  final List<ProductEntity> products;
  final String searchQuery;
  final ValueChanged<String> onSearch;
  final ValueChanged<ProductEntity> onSkuHit;

  const _ProductSearchBar({
    required this.products,
    required this.searchQuery,
    required this.onSearch,
    required this.onSkuHit,
  });

  @override
  ConsumerState<_ProductSearchBar> createState() => _ProductSearchBarState();
}

class _ProductSearchBarState extends ConsumerState<_ProductSearchBar> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.searchQuery);
  }

  @override
  void didUpdateWidget(covariant _ProductSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchQuery != oldWidget.searchQuery && widget.searchQuery != _controller.text) {
      _controller.text = widget.searchQuery;
      _controller.selection = TextSelection.collapsed(offset: _controller.text.length);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    widget.onSearch(value);
    final query = value.trim();
    if (query.isEmpty) {
      return;
    }

    final matches = widget.products
        .where((product) => (product.sku ?? '').toLowerCase() == query.toLowerCase())
        .toList(growable: false);
    if (matches.length != 1) {
      return;
    }

    widget.onSkuHit(matches.first);
    _controller.clear();
  }

  void _onScanPressed() {
    final s = ref.read(appStringsProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.cameraScanSoon)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    return TextField(
      controller: _controller,
      onChanged: _onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        isDense: true,
        hintText: s.searchNameSku,
        prefixIcon: const Icon(Icons.search),
        suffixIcon: IconButton(
          tooltip: s.scanSkuSoon,
          onPressed: _onScanPressed,
          icon: const Icon(Icons.qr_code_scanner),
        ),
      ),
    );
  }
}

class _ProductPanel extends StatelessWidget {
  final MenuState menuState;
  final PosState posState;
  final PosNotifier notifier;
  final double bottomPadding;
  final bool chromeVisible;
  final bool Function(ScrollNotification notification)? onScrollNotification;
  final void Function(ProductEntity product) onProductTap;

  const _ProductPanel({
    required this.menuState,
    required this.posState,
    required this.notifier,
    required this.onProductTap,
    this.bottomPadding = 0,
    this.chromeVisible = true,
    this.onScrollNotification,
  });

  @override
  Widget build(BuildContext context) {
    final menu = menuState.menu;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.paddingSmall),
        child: menu == null
            ? _MenuUnavailable(
                isLoading: menuState.isLoading || menuState.isSyncing,
                error: menuState.error,
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRect(
                    child: AnimatedSize(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      clipBehavior: Clip.hardEdge,
                      child: chromeVisible
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _ProductSearchBar(
                                  products: menu.sellableProducts,
                                  searchQuery: posState.searchQuery,
                                  onSearch: notifier.search,
                                  onSkuHit: (product) {
                                    onProductTap(product);
                                    notifier.search('');
                                  },
                                ),
                                const SizedBox(height: AppSizes.paddingSmall),
                                _GroupFilters(
                                  menu: menu,
                                  selectedGroupId: posState.selectedGroupId,
                                  onSelected: notifier.selectGroup,
                                ),
                                _CategoryFilters(
                                  menu: menu,
                                  selectedGroupId: posState.selectedGroupId,
                                  selectedCategoryId: posState.selectedCategoryId,
                                  onSelected: notifier.selectCategory,
                                ),
                                const SizedBox(height: AppSizes.paddingSmall),
                              ],
                            )
                          : const SizedBox(width: double.infinity),
                    ),
                  ),
                  Expanded(
                    child: NotificationListener<ScrollNotification>(
                      onNotification: onScrollNotification,
                      child: _ProductGrid(
                        products: _filteredProducts(menu, posState),
                        cartQuantities: {
                          for (final item in posState.items) item.product.id: item.quantity,
                        },
                        onToggleProduct: onProductTap,
                        onIncrease: notifier.increaseQuantity,
                        onDecrease: notifier.decreaseQuantity,
                        onCancel: notifier.removeProduct,
                        bottomPadding: bottomPadding,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  List<ProductEntity> _filteredProducts(MenuSnapshotEntity menu, PosState state) {
    final visibleGroupIds = menu.visibleGroups.map((group) => group.id).toSet();
    final categoryIds = menu.categories
        .where(
          (category) =>
              visibleGroupIds.contains(category.groupId) &&
              (state.selectedGroupId == null || category.groupId == state.selectedGroupId),
        )
        .map((category) => category.id)
        .toSet();
    final query = state.searchQuery.trim().toLowerCase();
    final products = menu.sellableProducts.where((product) {
      if (state.selectedCategoryId != null && product.categoryId != state.selectedCategoryId) {
        return false;
      }
      if (!categoryIds.contains(product.categoryId)) {
        return false;
      }

      if (query.isEmpty) {
        return true;
      }
      return MenuLocalizedText.searchBlob(product.name).contains(query) ||
          (product.note ?? '').toLowerCase().contains(query) ||
          (product.sku ?? '').toLowerCase().contains(query);
    }).toList(growable: false);

    return [...products]..sort((first, second) => first.sortOrder.compareTo(second.sortOrder));
  }
}

class _MenuUnavailable extends ConsumerWidget {
  final bool isLoading;
  final String? error;

  const _MenuUnavailable({
    required this.isLoading,
    required this.error,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLoading)
            const CircularProgressIndicator()
          else
            Icon(Icons.cloud_off_outlined, size: 48, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: AppSizes.padding),
          Text(error ?? s.menuNotSynced, textAlign: TextAlign.center),
          if (!isLoading) ...[
            const SizedBox(height: AppSizes.padding),
            OutlinedButton.icon(
              onPressed: ref.read(menuNotifierProvider.notifier).sync,
              icon: const Icon(Icons.sync),
              label: Text(s.syncAgain),
            ),
          ],
        ],
      ),
    );
  }
}

class _GroupFilters extends ConsumerWidget {
  final MenuSnapshotEntity menu;
  final String? selectedGroupId;
  final ValueChanged<String?> onSelected;

  const _GroupFilters({
    required this.menu,
    required this.selectedGroupId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final menuLocale = ref.watch(menuLocaleProvider);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterChip(label: s.all, selected: selectedGroupId == null, onPressed: () => onSelected(null)),
          for (final group in menu.visibleGroups) ...[
            const SizedBox(width: AppSizes.paddingSmall),
            _FilterChip(
              label: MenuLocalizedText.resolve(group.name, menuLocale),
              selected: selectedGroupId == group.id,
              onPressed: () => onSelected(group.id),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryFilters extends ConsumerWidget {
  final MenuSnapshotEntity menu;
  final String? selectedGroupId;
  final String? selectedCategoryId;
  final ValueChanged<String?> onSelected;

  const _CategoryFilters({
    required this.menu,
    required this.selectedGroupId,
    required this.selectedCategoryId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final menuLocale = ref.watch(menuLocaleProvider);
    final visibleGroupIds = menu.visibleGroups.map((group) => group.id).toSet();
    final categories = menu.categories
        .where(
          (category) =>
              visibleGroupIds.contains(category.groupId) &&
              (selectedGroupId == null || category.groupId == selectedGroupId),
        )
        .toList(growable: false)
      ..sort((first, second) => first.sortOrder.compareTo(second.sortOrder));

    // Hide duplicate category bar when group and category names match
    if (categories.length <= 1 && selectedGroupId != null) {
      return const SizedBox.shrink();
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Padding(
        padding: const EdgeInsets.only(top: AppSizes.paddingSmall),
        child: Row(
          children: [
            _FilterChip(label: s.allCategories, selected: selectedCategoryId == null, onPressed: () => onSelected(null)),
            for (final category in categories) ...[
              const SizedBox(width: AppSizes.paddingSmall),
              _FilterChip(
                label: MenuLocalizedText.resolve(category.name, menuLocale),
                selected: selectedCategoryId == category.id,
                onPressed: () => onSelected(category.id),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: selected,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      onSelected: (_) => onPressed(),
    );
  }
}

class _ProductGrid extends ConsumerWidget {
  final List<ProductEntity> products;
  final Map<String, double> cartQuantities;
  final ValueChanged<ProductEntity> onToggleProduct;
  final ValueChanged<String> onIncrease;
  final ValueChanged<String> onDecrease;
  final ValueChanged<String> onCancel;
  final double bottomPadding;

  const _ProductGrid({
    required this.products,
    required this.cartQuantities,
    required this.onToggleProduct,
    required this.onIncrease,
    required this.onDecrease,
    required this.onCancel,
    this.bottomPadding = 0,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (products.isEmpty) {
      return Center(child: Text(ref.watch(appStringsProvider).noProductsInCategory));
    }

    final compact = AppSizes.isCompact(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = compact
            ? 3
            : constraints.maxWidth >= 900
                ? 4
                : constraints.maxWidth >= 600
                    ? 3
                    : 2;

        return GridView.builder(
          padding: EdgeInsets.only(bottom: bottomPadding),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: AppSizes.paddingSmall,
            crossAxisSpacing: AppSizes.paddingSmall,
            childAspectRatio: compact ? 0.68 : 0.92,
          ),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            return _ProductCard(
              product: product,
              quantityInCart: cartQuantities[product.id] ?? 0,
              onToggle: () => onToggleProduct(product),
              onIncrease: () => onIncrease(product.id),
              onDecrease: () => onDecrease(product.id),
              onCancel: () => onCancel(product.id),
            );
          },
        );
      },
    );
  }
}

class _ProductCard extends ConsumerWidget {
  final ProductEntity product;
  final double quantityInCart;
  final VoidCallback onToggle;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;
  final VoidCallback onCancel;

  const _ProductCard({
    required this.product,
    required this.quantityInCart,
    required this.onToggle,
    required this.onIncrease,
    required this.onDecrease,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qty = quantityInCart.round();
    final icon = _iconForProduct(product);
    final selected = qty > 0;
    final displayName =
        MenuLocalizedText.resolve(product.name, ref.watch(menuLocaleProvider));

    return Material(
      color: selected ? AppColors.brand.withValues(alpha: 0.08) : Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(AppSizes.radius),
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(AppSizes.radius),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radius),
            border: Border.all(
              color: selected ? AppColors.brand : Theme.of(context).colorScheme.outlineVariant,
              width: selected ? 1.5 : 0.8,
            ),
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(6),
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
                                  iconSize: 32,
                                ),
                              )
                            : Icon(icon, size: 32, color: AppColors.brand),
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(height: 4),
                      _QtyControls(
                        quantity: qty,
                        onIncrease: onIncrease,
                        onDecrease: onDecrease,
                        onCancel: onCancel,
                      ),
                    ],
                    const SizedBox(height: 4),
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              displayName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11, height: 1.2),
                            ),
                          ),
                          Text(
                            LakAmountInput.formatLak(product.effectivePrice),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                              color: AppColors.charcoal.withValues(alpha: 0.9),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (qty > 0)
                Positioned(
                  top: 4,
                  right: 4,
                  child: CircleAvatar(
                    radius: 11,
                    backgroundColor: AppColors.brand,
                    foregroundColor: Colors.white,
                    child: Icon(
                      Icons.shopping_cart,
                      size: 12,
                      color: Colors.white.withValues(alpha: 0.95),
                    ),
                  ),
                ),
              if (qty > 0)
                Positioned(
                  top: 4,
                  left: 4,
                  child: CircleAvatar(
                    radius: 11,
                    backgroundColor: AppColors.brand,
                    foregroundColor: Colors.white,
                    child: Text(
                      qty > 99 ? '99+' : '$qty',
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QtyControls extends StatelessWidget {
  final int quantity;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;
  final VoidCallback onCancel;

  const _QtyControls({
    required this.quantity,
    required this.onIncrease,
    required this.onDecrease,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _QtyIconButton(icon: Icons.remove, onPressed: onDecrease),
        Expanded(
          child: Text(
            '$quantity',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
          ),
        ),
        _QtyIconButton(icon: Icons.add, onPressed: onIncrease),
        const SizedBox(width: 2),
        _QtyIconButton(icon: Icons.close, onPressed: onCancel, tone: Colors.redAccent),
      ],
    );
  }
}

class _QtyIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final Color? tone;

  const _QtyIconButton({
    required this.icon,
    required this.onPressed,
    this.tone,
  });

  @override
  Widget build(BuildContext context) {
    final color = tone ?? AppColors.brand;

    return SizedBox(
      width: 26,
      height: 26,
      child: Material(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(6),
          child: Icon(icon, size: 16, color: color),
        ),
      ),
    );
  }
}

IconData _iconForProduct(ProductEntity product) {
  final key = '${product.categoryId} ${product.id} ${product.name}'.toLowerCase();
  if (key.contains('accommodation') || key.contains('room') || key.contains('hotel')) {
    return Icons.hotel_outlined;
  }
  if (key.contains('activit') ||
      key.contains('kayak') ||
      key.contains('zipline') ||
      key.contains('tubing') ||
      key.contains('climb')) {
    return Icons.sports_handball_outlined;
  }
  if (key.contains('bus') || key.contains('shuttle')) {
    return Icons.directions_bus_outlined;
  }
  if (key.contains('balloon') || key.contains('paraglid')) {
    return Icons.paragliding;
  }
  if (key.contains('buggy')) {
    return Icons.directions_car_outlined;
  }
  if (key.contains('laundry') || key.contains('wash') || key.contains('dryer')) {
    return Icons.local_laundry_service_outlined;
  }
  if (key.contains('train')) {
    return Icons.train_outlined;
  }
  if (key.contains('scooter') || key.contains('tutu') || key.contains('transport')) {
    return Icons.two_wheeler_outlined;
  }
  if (key.contains('gasoline') || key.contains('expense')) {
    return Icons.payments_outlined;
  }
  return Icons.shopping_bag_outlined;
}

/// Pull-up cart panel on small screens
class _CartSheet extends ConsumerWidget {
  final ScrollController scrollController;
  final PosState state;
  final PosNotifier notifier;
  final PanelController panelController;
  final VoidCallback onCheckout;

  const _CartSheet({
    required this.scrollController,
    required this.state,
    required this.notifier,
    required this.panelController,
    required this.onCheckout,
  });

  static const _cartInk = Color(0xFF1A4D8C);
  static const _cartSoftBg = Color(0xF2FFF4EB);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final isOpen = panelController.isAttached && panelController.isPanelOpen;
    final count = state.totalQuantity.round();
    final lastItem = state.items.isEmpty ? null : state.items.last;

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
                  onTap: () {
                    if (!panelController.isAttached) {
                      return;
                    }
                    if (panelController.isPanelOpen) {
                      panelController.close();
                    } else {
                      panelController.open();
                    }
                  },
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
                          backgroundColor: count > 0 ? AppColors.brand : AppColors.charcoal.withValues(alpha: 0.35),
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
                            onTap: () {
                              if (!panelController.isAttached) {
                                return;
                              }
                              if (panelController.isPanelOpen) {
                                panelController.close();
                              } else {
                                panelController.open();
                              }
                            },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  state.items.isEmpty
                                      ? s.cartEmpty
                                      : LakAmountInput.formatLak(state.subtotal),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                    color: AppColors.brand,
                                  ),
                                ),
                                Text(
                                  state.items.isEmpty
                                      ? s.tapProductsToAdd
                                      : (isOpen
                                          ? s.tapToCollapse
                                          : (lastItem == null
                                              ? s.itemsPullUp(count)
                                              : '${MenuLocalizedText.resolve(lastItem.product.name, ref.watch(menuLocaleProvider))} · ${s.pullUp}')),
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
                        _BarQtyButton(
                          icon: Icons.remove,
                          enabled: lastItem != null,
                          onPressed: lastItem == null
                              ? null
                              : () => notifier.decreaseQuantity(lastItem.product.id),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            lastItem == null ? '0' : '${lastItem.quantity.round()}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                              color: _cartInk,
                            ),
                          ),
                        ),
                        _BarQtyButton(
                          icon: Icons.add,
                          enabled: lastItem != null,
                          onPressed: lastItem == null
                              ? null
                              : () => notifier.increaseQuantity(lastItem.product.id),
                        ),
                        const SizedBox(width: 6),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.brand,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: AppColors.brand.withValues(alpha: 0.35),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            minimumSize: const Size(0, 36),
                          ),
                          onPressed: state.items.isEmpty || state.isCheckingOut ? null : onCheckout,
                          child: state.isCheckingOut
                              ? const SizedBox.square(
                                  dimension: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : Text(
                                  s.checkout,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                        ),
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
            child: state.items.isEmpty
                ? ListView(
                    controller: scrollController,
                    padding: EdgeInsets.only(bottom: bottom + AppSizes.padding),
                    children: [
                      const SizedBox(height: 24),
                      Center(
                        child: Text(
                          s.tapTourProduct,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: _cartInk,
                          ),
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
                    itemCount: state.items.length + (state.error != null ? 1 : 0),
                    separatorBuilder: (context, index) => Divider(
                      height: 1,
                      color: AppColors.brand.withValues(alpha: 0.2),
                    ),
                    itemBuilder: (context, index) {
                      if (state.error != null && index == state.items.length) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: AppSizes.paddingSmall),
                          child: Text(
                            state.error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        );
                      }
                      return _CartItemTile(item: state.items[index], notifier: notifier);
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _BarQtyButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback? onPressed;

  const _BarQtyButton({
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

class _CartPanel extends ConsumerWidget {
  final PosState state;
  final PosNotifier notifier;
  final VoidCallback onCheckout;

  const _CartPanel({
    required this.state,
    required this.notifier,
    required this.onCheckout,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  s.currentOrder,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                Text(s.itemsCount(state.totalQuantity.round())),
              ],
            ),
            const Divider(height: AppSizes.paddingLarge),
            Expanded(
              child: state.items.isEmpty
                  ? Center(child: Text(s.tapTourProduct))
                  : ListView.separated(
                      itemCount: state.items.length,
                      separatorBuilder: (context, index) => const Divider(),
                      itemBuilder: (context, index) => _CartItemTile(
                        item: state.items[index],
                        notifier: notifier,
                      ),
                    ),
            ),
            const Divider(height: AppSizes.paddingLarge),
            _TotalRow(label: s.subtotal, value: state.subtotal.toStringAsFixed(0)),
            const SizedBox(height: AppSizes.paddingSmall),
            _TotalRow(label: s.total, value: state.subtotal.toStringAsFixed(0), isEmphasized: true),
            if (state.error != null) ...[
              const SizedBox(height: AppSizes.paddingSmall),
              Text(state.error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            if (state.lastOrderNo != null && state.items.isEmpty) ...[
              const SizedBox(height: AppSizes.paddingSmall),
              Text(s.lastOrder(state.lastOrderNo!), textAlign: TextAlign.center),
            ],
            const SizedBox(height: AppSizes.padding),
            FilledButton.icon(
              onPressed: state.items.isEmpty || state.isCheckingOut ? null : onCheckout,
              icon: state.isCheckingOut
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.payments_outlined),
              label: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSizes.paddingSmall),
                child: Text(s.checkout),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartItemTile extends ConsumerWidget {
  final CartItemEntity item;
  final PosNotifier notifier;

  const _CartItemTile({
    required this.item,
    required this.notifier,
  });

  static const _cartInk = Color(0xFF1A4D8C);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final displayName =
        MenuLocalizedText.resolve(item.product.name, ref.watch(menuLocaleProvider));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: _cartInk,
                  ),
                ),
                Text(
                  LakAmountInput.formatLak(item.total),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    color: AppColors.brand,
                  ),
                ),
                if (item.techNo != null && item.techNo!.isNotEmpty)
                  Text(
                    '[${ref.watch(appStringsProvider).navTechnicians}: ${item.techNo} ${item.techName ?? ""}${item.serviceType == "request" ? " (${ref.watch(appStringsProvider).requestService})" : ""}]',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          _BarQtyButton(
            icon: Icons.remove,
            enabled: true,
            onPressed: () => notifier.decreaseQuantity(item.product.id),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '${item.quantity.round()}',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: _cartInk,
              ),
            ),
          ),
          _BarQtyButton(
            icon: Icons.add,
            enabled: true,
            onPressed: () => notifier.increaseQuantity(item.product.id),
          ),
          const SizedBox(width: 2),
          _BarQtyButton(
            icon: Icons.close,
            enabled: true,
            onPressed: () => notifier.removeProduct(item.product.id),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isEmphasized;

  const _TotalRow({
    required this.label,
    required this.value,
    this.isEmphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = isEmphasized
        ? Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)
        : Theme.of(context).textTheme.bodyLarge;

    return Row(
      children: [
        Text(label, style: style),
        const Spacer(),
        Text(LakAmountInput.formatLak(double.tryParse(value) ?? 0), style: style),
      ],
    );
  }
}
