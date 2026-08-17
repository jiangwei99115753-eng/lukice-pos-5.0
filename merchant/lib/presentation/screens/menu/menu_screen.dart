import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_providers.dart';
import '../../../core/constants/app_support.dart';
import '../../../core/errors/app_error_codes.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/services/menu/menu_code_prefix.dart';
import '../../../core/services/menu/menu_localized_text.dart';
import '../../../core/services/sales/lak_amount_input.dart';
import '../../../core/themes/app_sizes.dart';
import '../../../domain/entities/company_menu_member_entity.dart';
import '../../../domain/entities/menu_category_entity.dart';
import '../../../domain/entities/menu_group_entity.dart';
import '../../../domain/entities/menu_snapshot_entity.dart';
import '../../../domain/entities/product_entity.dart';
import '../../providers/auth/auth_notifier.dart';
import '../../providers/locale/locale_notifier.dart';
import '../../providers/menu/menu_notifier.dart';
import '../../providers/menu/menu_state.dart';
import '../../widgets/app_empty_state.dart';
import 'components/local_price_dialog.dart';

MenuSnapshotEntity _catalogForMode(MenuSnapshotEntity menu, {required bool restaurantMode}) {
  return restaurantMode ? MenuCodePrefix.restaurantCatalog(menu) : menu;
}

class MenuScreen extends ConsumerWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authNotifierProvider.select((s) => s.session));
    final restaurantMode = session?.user.isRestaurantMode ?? false;
    final denyCode = session == null
        ? null
        : ref.watch(billingLocalGuardProvider).denyReason(session);
    final s = ref.watch(appStringsProvider);
    if (denyCode != null) {
      final err = AppErrors.byCode(denyCode) ?? AppErrors.subscriptionExpired;
      return Scaffold(
        appBar: AppBar(title: Text(s.menuTitle)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.paddingLarge),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppErrors.warningOf(err),
                  textAlign: TextAlign.center,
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

    final state = ref.watch(menuNotifierProvider);
    final notifier = ref.read(menuNotifierProvider.notifier);
    final menu = state.menu;
    final stoppedCount = menu == null
        ? 0
        : _catalogForMode(menu, restaurantMode: restaurantMode).stoppedProducts.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(restaurantMode ? s.menuTitleRestaurant : s.menuTitle),
        actions: [
          if (menu != null)
            TextButton(
              onPressed: state.isSavingPrice
                  ? null
                  : () => _StoppedSaleSheet.show(
                        context,
                        catalog: _catalogForMode(menu, restaurantMode: restaurantMode),
                        strings: s,
                      ),
              child: Text(s.stoppedSaleCount(stoppedCount)),
            ),
          if (menu != null && !restaurantMode)
            IconButton(
              tooltip: s.selectGroupsTooltip,
              onPressed: state.isSavingPreferences
                  ? null
                  : () async {
                      final result = await showDialog<_GroupSelectionResult>(
                        context: context,
                        builder: (context) => _GroupSelectionDialog(
                          groups: menu.groups,
                          selectedGroupIds: menu.selectedGroupIds,
                          strings: s,
                          canEditCompanyAccounts:
                              session?.user.isAdminOrAccountant == true,
                          selfUserId: session?.user.id ?? '',
                        ),
                      );
                      if (result != null) {
                        await notifier.saveSelectedGroups(
                          result.groupIds,
                          targetUserId: result.targetUserId,
                        );
                        if (context.mounted &&
                            result.targetUserId.isNotEmpty &&
                            result.targetUserId != session?.user.id) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('已保存该公司账号的菜单偏好')),
                          );
                        }
                      }
                    },
              icon: const Icon(Icons.tune),
            ),
          IconButton(
            tooltip: s.sync,
            onPressed: state.isSyncing ? null : notifier.sync,
            icon: const Icon(Icons.sync),
          ),
        ],
      ),
      body: _MenuBody(
        state: state,
        restaurantMode: restaurantMode,
        strings: s,
        supportContact: AppSupport.contactDisplay(session?.supportWhatsapp),
      ),
    );
  }
}

class _MenuBody extends StatelessWidget {
  final MenuState state;
  final bool restaurantMode;
  final AppStrings strings;
  final String supportContact;

  const _MenuBody({
    required this.state,
    required this.restaurantMode,
    required this.strings,
    required this.supportContact,
  });

  @override
  Widget build(BuildContext context) {
    final s = strings;
    final menu = state.menu;
    if (state.isLoading && menu == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (menu == null) {
      return AppEmptyState(
        icon: Icons.cloud_off_outlined,
        title: s.menuNotSynced,
        message: state.error ?? '${s.connectAndSync}\n$supportContact',
      );
    }

    final catalog = _catalogForMode(menu, restaurantMode: restaurantMode);
    // Retail and restaurant both respect selectedGroupIds (Sheet UserMenu prefs).
    final groups = catalog.visibleGroups;

    return Column(
      children: [
        if (state.isSyncing) const LinearProgressIndicator(),
        if (state.error != null) _ErrorBanner(message: state.error!),
        Expanded(
          child: groups.isEmpty
              ? AppEmptyState(
                  icon: Icons.filter_alt_off_outlined,
                  title: restaurantMode ? s.noRestaurantMenu : s.noGroupsSelected,
                  message: restaurantMode
                      ? '${s.syncSichuanHint}\n$supportContact'
                      : s.tapFilterHint,
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(AppSizes.padding),
                  itemCount: groups.length,
                  itemBuilder: (context, index) {
                    final group = groups[index];
                    return _MenuGroupCard(
                      group: group,
                      categories: catalog.categories,
                      products: catalog.sellableProducts,
                      salesQuantity: catalog.groupSalesQuantities[group.id] ?? 0,
                      strings: s,
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _MenuGroupCard extends ConsumerWidget {
  final MenuGroupEntity group;
  final List<MenuCategoryEntity> categories;
  final List<ProductEntity> products;
  final double salesQuantity;
  final AppStrings strings;

  const _MenuGroupCard({
    required this.group,
    required this.categories,
    required this.products,
    required this.salesQuantity,
    required this.strings,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menuLocale = ref.watch(menuLocaleProvider);
    final groupCategories = categories.where((category) => category.groupId == group.id).toList(growable: false)
      ..sort((first, second) => first.sortOrder.compareTo(second.sortOrder));

    return Card(
      margin: const EdgeInsets.only(bottom: AppSizes.padding),
      child: ExpansionTile(
        initiallyExpanded: true,
        title: Text(
          MenuLocalizedText.resolve(group.name, menuLocale),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: salesQuantity > 0 ? Text(strings.totalSold(salesQuantity)) : null,
        children: [
          for (final category in groupCategories)
            _CategorySection(
              category: category,
              products: products.where((product) => product.categoryId == category.id).toList(growable: false),
              strings: strings,
              menuLocale: menuLocale,
            ),
        ],
      ),
    );
  }
}

class _CategorySection extends StatelessWidget {
  final MenuCategoryEntity category;
  final List<ProductEntity> products;
  final AppStrings strings;
  final AppLocale menuLocale;

  const _CategorySection({
    required this.category,
    required this.products,
    required this.strings,
    required this.menuLocale,
  });

  @override
  Widget build(BuildContext context) {
    final sortedProducts = [...products]..sort((first, second) => first.sortOrder.compareTo(second.sortOrder));

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.padding,
        AppSizes.paddingSmall,
        AppSizes.padding,
        AppSizes.padding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            MenuLocalizedText.resolve(category.name, menuLocale),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: AppSizes.paddingSmall),
          for (final product in sortedProducts)
            _ProductTile(product: product, strings: strings, menuLocale: menuLocale),
        ],
      ),
    );
  }
}

class _ProductTile extends ConsumerWidget {
  final ProductEntity product;
  final AppStrings strings;
  final AppLocale menuLocale;

  const _ProductTile({
    required this.product,
    required this.strings,
    required this.menuLocale,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSavingPrice = ref.watch(menuNotifierProvider.select((state) => state.isSavingPrice));
    final subtitleParts = [
      if (product.note != null) product.note!,
      if (product.hasCustomPrice)
        strings.googleBasePrice(LakAmountInput.formatLak(product.price, fractionDigits: 2)),
    ];

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const CircleAvatar(child: Icon(Icons.local_activity_outlined)),
      title: Text(MenuLocalizedText.resolve(product.name, menuLocale)),
      subtitle: subtitleParts.isEmpty ? null : Text(subtitleParts.join(' · ')),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (product.hasCustomPrice) const Icon(Icons.phone_android, size: 18),
          const SizedBox(width: AppSizes.paddingSmall),
          Text(LakAmountInput.formatLak(product.effectivePrice, fractionDigits: 2), style: const TextStyle(fontWeight: FontWeight.w700)),
          IconButton(
            tooltip: strings.editLocalPrice,
            onPressed: isSavingPrice
                ? null
                : () async {
                    final result = await LocalPriceDialog.show(context, product: product);
                    if (result == null) {
                      return;
                    }
                    final notifier = ref.read(menuNotifierProvider.notifier);
                    if (result.markStopped) {
                      await notifier.setStoppedSale(
                        productId: product.id,
                        stopped: true,
                      );
                    } else {
                      await notifier.setCustomPrice(
                        productId: product.id,
                        price: result.price,
                      );
                    }
                  },
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
    );
  }
}

class _StoppedSaleSheet {
  _StoppedSaleSheet._();

  static Future<void> show(
    BuildContext context, {
    required MenuSnapshotEntity catalog,
    required AppStrings strings,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _StoppedSaleSheetBody(
        initialCatalog: catalog,
        strings: strings,
      ),
    );
  }
}

class _StoppedSaleSheetBody extends ConsumerWidget {
  final MenuSnapshotEntity initialCatalog;
  final AppStrings strings;

  const _StoppedSaleSheetBody({
    required this.initialCatalog,
    required this.strings,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = strings;
    final menuLocale = ref.watch(menuLocaleProvider);
    final isSavingPrice = ref.watch(menuNotifierProvider.select((state) => state.isSavingPrice));
    final restaurantMode =
        ref.watch(authNotifierProvider.select((state) => state.session?.user.isRestaurantMode)) ??
            false;
    final liveMenu = ref.watch(menuNotifierProvider.select((state) => state.menu));
    final catalog = liveMenu == null
        ? initialCatalog
        : _catalogForMode(liveMenu, restaurantMode: restaurantMode);
    final stopped = [...catalog.stoppedProducts]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.padding,
          AppSizes.paddingSmall,
          AppSizes.padding,
          AppSizes.padding,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.stoppedSaleTitle, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSizes.paddingSmall),
            if (stopped.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSizes.paddingLarge),
                child: Text(s.stoppedSaleEmpty, textAlign: TextAlign.center),
              )
            else
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.55,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: stopped.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final product = stopped[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(MenuLocalizedText.resolve(product.name, menuLocale)),
                      subtitle: Text(
                        LakAmountInput.formatLak(product.effectivePrice, fractionDigits: 2),
                      ),
                      trailing: TextButton(
                        onPressed: isSavingPrice
                            ? null
                            : () async {
                                await ref.read(menuNotifierProvider.notifier).setStoppedSale(
                                      productId: product.id,
                                      stopped: false,
                                    );
                              },
                        child: Text(s.restoreToMenu),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.paddingSmall),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: Theme.of(context).colorScheme.onErrorContainer),
            const SizedBox(width: AppSizes.paddingSmall),
            Expanded(
              child: Text(message, style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer)),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupSelectionResult {
  final Set<String> groupIds;
  final String targetUserId;

  const _GroupSelectionResult({
    required this.groupIds,
    this.targetUserId = '',
  });
}

class _GroupSelectionDialog extends ConsumerStatefulWidget {
  final List<MenuGroupEntity> groups;
  final Set<String> selectedGroupIds;
  final AppStrings strings;
  final bool canEditCompanyAccounts;
  final String selfUserId;

  const _GroupSelectionDialog({
    required this.groups,
    required this.selectedGroupIds,
    required this.strings,
    this.canEditCompanyAccounts = false,
    this.selfUserId = '',
  });

  @override
  ConsumerState<_GroupSelectionDialog> createState() => _GroupSelectionDialogState();
}

class _GroupSelectionDialogState extends ConsumerState<_GroupSelectionDialog> {
  late Set<String> _selectedGroupIds = {...widget.selectedGroupIds};
  String _targetUserId = '';
  List<CompanyMenuMemberEntity> _members = const [];
  bool _loadingMembers = false;

  @override
  void initState() {
    super.initState();
    _targetUserId = widget.selfUserId;
    if (widget.canEditCompanyAccounts) {
      _loadingMembers = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadMembers());
    }
  }

  Future<void> _loadMembers() async {
    final members = await ref.read(menuNotifierProvider.notifier).listCompanyMembers();
    if (!mounted) {
      return;
    }
    setState(() {
      _members = members;
      _loadingMembers = false;
      if (_targetUserId.isEmpty && widget.selfUserId.isNotEmpty) {
        _targetUserId = widget.selfUserId;
      }
    });
  }

  void _onTargetChanged(String? userId) {
    final id = userId ?? widget.selfUserId;
    setState(() {
      _targetUserId = id;
      if (id.isEmpty || id == widget.selfUserId) {
        _selectedGroupIds = {...widget.selectedGroupIds};
        return;
      }
      CompanyMenuMemberEntity? member;
      for (final m in _members) {
        if (m.id == id) {
          member = m;
          break;
        }
      }
      _selectedGroupIds = {...?member?.selectedGroupIds};
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final menuLocale = ref.watch(menuLocaleProvider);
    return AlertDialog(
      title: Text(s.selectGroups),
      content: SizedBox(
        width: 420,
        height: 440,
        child: Column(
          children: [
            if (widget.canEditCompanyAccounts) ...[
              if (_loadingMembers)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: LinearProgressIndicator(),
                )
              else if (_members.length > 1)
                DropdownButtonFormField<String>(
                  value: _targetUserId.isEmpty ? widget.selfUserId : _targetUserId,
                  decoration: const InputDecoration(
                    labelText: '账号（admin/会计可改本公司）',
                    isDense: true,
                  ),
                  items: [
                    for (final m in _members)
                      DropdownMenuItem(
                        value: m.id,
                        child: Text(
                          '${m.displayName}${m.jobTitle.isNotEmpty ? ' · ${m.jobTitle}' : ''}'
                          '${m.id == widget.selfUserId ? '（本机）' : ''}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: _onTargetChanged,
                ),
              if (_members.length > 1) const SizedBox(height: 8),
            ],
            Expanded(
              child: ListView(
                children: [
                  for (final group in widget.groups)
                    CheckboxListTile(
                      value: _selectedGroupIds.contains(group.id),
                      title: Text(MenuLocalizedText.resolve(group.name, menuLocale)),
                      onChanged: (selected) {
                        setState(() {
                          if (selected ?? false) {
                            _selectedGroupIds.add(group.id);
                          } else {
                            _selectedGroupIds.remove(group.id);
                          }
                        });
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.cancel)),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            _GroupSelectionResult(
              groupIds: _selectedGroupIds,
              targetUserId: _targetUserId == widget.selfUserId ? '' : _targetUserId,
            ),
          ),
          child: Text(s.save),
        ),
      ],
    );
  }
}
