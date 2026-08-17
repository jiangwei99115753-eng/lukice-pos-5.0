import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_brand.dart';
import '../../../core/themes/app_colors.dart';
import '../../../core/themes/app_sizes.dart';
import '../../providers/exchange_rates/fx_access.dart';
import '../../providers/locale/locale_notifier.dart';
import '../../providers/main/main_nav_provider.dart';
import '../../providers/pos/pos_chrome_provider.dart';
import '../../providers/sync/sync_notifier.dart';
import '../../widgets/brand_mark.dart';

class MainScreen extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const MainScreen({
    required this.navigationShell,
    super.key,
  });

  void _onDestinationSelected(WidgetRef ref, int uiIndex, bool showExchange) {
    final branch = MainNavBranches.branchForUiIndex(
      uiIndex,
      showExchange: showExchange,
    );
    if (branch != MainNavBranches.pos) {
      ref.read(posChromeVisibleProvider.notifier).state = true;
    } else {
      ref.read(mainNavExpandedProvider.notifier).state = false;
    }
    navigationShell.goBranch(
      branch,
      initialLocation: branch == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(syncNotifierProvider);
    final s = ref.watch(appStringsProvider);
    final showExchange = ref.watch(canAccessExchangeProvider);
    final isCompact = AppSizes.isCompact(context);
    final chromeVisible = ref.watch(posChromeVisibleProvider);
    final navExpanded = ref.watch(mainNavExpandedProvider);
    final branchIndex = navigationShell.currentIndex;
    final hideBottomNav =
        isCompact && branchIndex == MainNavBranches.pos && !chromeVisible;

    // Kick unauthorized users off the exchange branch.
    if (!showExchange && branchIndex == MainNavBranches.exchange) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (navigationShell.currentIndex == MainNavBranches.exchange) {
          navigationShell.goBranch(MainNavBranches.pos);
        }
      });
    }

    final uiSelected = MainNavBranches.uiIndexForBranch(
      branchIndex,
      showExchange: showExchange,
    );

    final labels = (
      pos: s.navPos,
      menu: s.navMenu,
      transactions: s.navTransactions,
      expenses: s.navExpenses,
      exchange: s.navExchange,
      settings: s.navSettings,
    );

    return Scaffold(
      body: isCompact
          ? navigationShell
          : Row(
              children: [
                if (navExpanded) ...[
                  _DesktopNavigation(
                    selectedIndex: uiSelected,
                    showExchange: showExchange,
                    onDestinationSelected: (i) =>
                        _onDestinationSelected(ref, i, showExchange),
                    onCollapse: () =>
                        ref.read(mainNavExpandedProvider.notifier).state = false,
                    labels: (
                      pos: labels.pos,
                      menu: labels.menu,
                      transactions: labels.transactions,
                      expenses: labels.expenses,
                      exchange: labels.exchange,
                      settings: labels.settings,
                      hideMenu: s.hideMenu,
                    ),
                  ),
                  const VerticalDivider(width: 1),
                ] else
                  _CollapsedNavStrip(
                    onExpand: () =>
                        ref.read(mainNavExpandedProvider.notifier).state = true,
                    openMenuTooltip: s.openMenu,
                  ),
                Expanded(child: navigationShell),
              ],
            ),
      bottomNavigationBar: isCompact
          ? ClipRect(
              child: AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                clipBehavior: Clip.hardEdge,
                child: hideBottomNav
                    ? const SizedBox(width: double.infinity)
                    : _MobileNavigation(
                        selectedIndex: uiSelected,
                        showExchange: showExchange,
                        onDestinationSelected: (i) =>
                            _onDestinationSelected(ref, i, showExchange),
                        labels: labels,
                      ),
              ),
            )
          : null,
    );
  }
}

class _CollapsedNavStrip extends StatelessWidget {
  final VoidCallback onExpand;
  final String openMenuTooltip;

  const _CollapsedNavStrip({required this.onExpand, required this.openMenuTooltip});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SizedBox(
        width: 48,
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 8),
              IconButton(
                tooltip: openMenuTooltip,
                onPressed: onExpand,
                icon: const Icon(Icons.menu),
              ),
              const SizedBox(height: 8),
              const BrandMark(),
            ],
          ),
        ),
      ),
    );
  }
}

typedef _NavLabels = ({
  String pos,
  String menu,
  String transactions,
  String expenses,
  String exchange,
  String settings,
});

typedef _DesktopNavLabels = ({
  String pos,
  String menu,
  String transactions,
  String expenses,
  String exchange,
  String settings,
  String hideMenu,
});

List<NavigationRailDestination> _railDestinations(_DesktopNavLabels labels, bool showExchange) {
  return [
    NavigationRailDestination(
      icon: const Icon(Icons.point_of_sale_outlined),
      selectedIcon: const Icon(Icons.point_of_sale),
      label: Text(labels.pos),
    ),
    NavigationRailDestination(
      icon: const Icon(Icons.restaurant_menu_outlined),
      selectedIcon: const Icon(Icons.restaurant_menu),
      label: Text(labels.menu),
    ),
    NavigationRailDestination(
      icon: const Icon(Icons.receipt_long_outlined),
      selectedIcon: const Icon(Icons.receipt_long),
      label: Text(labels.transactions),
    ),
    NavigationRailDestination(
      icon: const Icon(Icons.payments_outlined),
      selectedIcon: const Icon(Icons.payments),
      label: Text(labels.expenses),
    ),
    if (showExchange)
      NavigationRailDestination(
        icon: const Icon(Icons.currency_exchange_outlined),
        selectedIcon: const Icon(Icons.currency_exchange),
        label: Text(labels.exchange),
      ),
    NavigationRailDestination(
      icon: const Icon(Icons.settings_outlined),
      selectedIcon: const Icon(Icons.settings),
      label: Text(labels.settings),
    ),
  ];
}

List<NavigationDestination> _barDestinations(_NavLabels labels, bool showExchange) {
  return [
    NavigationDestination(
      icon: const Icon(Icons.point_of_sale_outlined),
      selectedIcon: const Icon(Icons.point_of_sale),
      label: labels.pos,
    ),
    NavigationDestination(
      icon: const Icon(Icons.restaurant_menu_outlined),
      selectedIcon: const Icon(Icons.restaurant_menu),
      label: labels.menu,
    ),
    NavigationDestination(
      icon: const Icon(Icons.receipt_long_outlined),
      selectedIcon: const Icon(Icons.receipt_long),
      label: labels.transactions,
    ),
    NavigationDestination(
      icon: const Icon(Icons.payments_outlined),
      selectedIcon: const Icon(Icons.payments),
      label: labels.expenses,
    ),
    if (showExchange)
      NavigationDestination(
        icon: const Icon(Icons.currency_exchange_outlined),
        selectedIcon: const Icon(Icons.currency_exchange),
        label: labels.exchange,
      ),
    NavigationDestination(
      icon: const Icon(Icons.settings_outlined),
      selectedIcon: const Icon(Icons.settings),
      label: labels.settings,
    ),
  ];
}

class _DesktopNavigation extends StatelessWidget {
  final int selectedIndex;
  final bool showExchange;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onCollapse;
  final _DesktopNavLabels labels;

  const _DesktopNavigation({
    required this.selectedIndex,
    required this.showExchange,
    required this.onDestinationSelected,
    required this.onCollapse,
    required this.labels,
  });

  @override
  Widget build(BuildContext context) {
    final isExtended = MediaQuery.sizeOf(context).width >= 1100;

    return NavigationRail(
      extended: isExtended,
      minExtendedWidth: AppSizes.desktopNavigationWidth,
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      leading: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSizes.paddingSmall),
        child: Column(
          children: [
            IconButton(
              tooltip: labels.hideMenu,
              onPressed: onCollapse,
              icon: const Icon(Icons.menu_open),
            ),
            const SizedBox(height: 4),
            isExtended ? const _BrandLockup() : const BrandMark(),
          ],
        ),
      ),
      destinations: _railDestinations(labels, showExchange),
    );
  }
}

class _MobileNavigation extends StatelessWidget {
  final int selectedIndex;
  final bool showExchange;
  final ValueChanged<int> onDestinationSelected;
  final _NavLabels labels;

  const _MobileNavigation({
    required this.selectedIndex,
    required this.showExchange,
    required this.onDestinationSelected,
    required this.labels,
  });

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      height: 56,
      labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      destinations: _barDestinations(labels, showExchange),
    );
  }
}

class _BrandLockup extends StatelessWidget {
  const _BrandLockup();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrandMark(),
        SizedBox(width: AppSizes.paddingSmall),
        Text(
          kAppDisplayName,
          style: TextStyle(
            color: AppColors.charcoal,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
