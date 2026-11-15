import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../presentation/providers/auth/auth_notifier.dart';
import '../../presentation/screens/auth/auth_loading_screen.dart';
import '../../presentation/screens/auth/device_pending/device_pending_screen.dart';
import '../../presentation/screens/auth/sign_in/sign_in_screen.dart';
import '../../presentation/screens/expenses/expenses_screen.dart';
import '../../presentation/screens/main/main_screen.dart';
import '../../presentation/screens/menu/menu_screen.dart';
import '../../presentation/screens/pos/pos_home_screen.dart';
import '../../presentation/screens/restaurant/restaurant_order_screen.dart';
import '../../presentation/screens/settings/settings_screen.dart';
import '../../presentation/screens/settings/account/change_password_screen.dart';
import '../../presentation/screens/settings/error_codes/error_codes_screen.dart';
import '../../presentation/screens/settings/exchange_rates/exchange_rates_screen.dart';
import '../../presentation/screens/settings/printer/printer_settings_screen.dart';
import '../../presentation/screens/settings/sync/sync_status_screen.dart';
import '../../presentation/screens/settings/technicians/technicians_screen.dart';
import '../../presentation/screens/settlement/settlement_products_screen.dart';
import '../../presentation/screens/settlement/settlement_screen.dart';
import '../../presentation/screens/transactions/transactions_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final authStateNotifier = ValueNotifier(ref.read(authNotifierProvider));
  ref.onDispose(authStateNotifier.dispose);
  ref.listen(authNotifierProvider, (_, next) {
    authStateNotifier.value = next;
  });

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.root,
    refreshListenable: authStateNotifier,
    redirect: (context, state) {
      final authState = authStateNotifier.value;
      final location = state.matchedLocation;

      if (authState.isChecking) {
        return location == AppRoutes.root ? null : AppRoutes.root;
      }

      if (authState.isAuthenticated) {
        return _isAuthLocation(location) ? AppRoutes.pos : null;
      }

      if (authState.isPendingApproval) {
        return location == AppRoutes.devicePending ? null : AppRoutes.devicePending;
      }

      return location == AppRoutes.signIn ? null : AppRoutes.signIn;
    },
    routes: [
      GoRoute(
        path: AppRoutes.root,
        builder: (context, state) => const AuthLoadingScreen(),
      ),
      GoRoute(
        path: AppRoutes.signIn,
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: AppRoutes.devicePending,
        builder: (context, state) => const DevicePendingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.pos,
                pageBuilder: (context, state) {
                  return const NoTransitionPage<void>(child: PosHomeScreen());
                },
                routes: [
                  GoRoute(
                    path: 'order',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => const RestaurantOrderScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.menu,
                pageBuilder: (context, state) {
                  return const NoTransitionPage<void>(child: MenuScreen());
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.transactions,
                pageBuilder: (context, state) {
                  return const NoTransitionPage<void>(child: TransactionsScreen());
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.expenses,
                pageBuilder: (context, state) {
                  return const NoTransitionPage<void>(child: ExpensesScreen());
                },
                routes: [
                  GoRoute(
                    path: 'settlement',
                    builder: (context, state) => const SettlementScreen(),
                    routes: [
                      GoRoute(
                        path: 'products',
                        builder: (context, state) => const SettlementProductsScreen(),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.exchange,
                pageBuilder: (context, state) {
                  return const NoTransitionPage<void>(child: ExchangeRatesScreen());
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                pageBuilder: (context, state) {
                  return const NoTransitionPage<void>(child: SettingsScreen());
                },
                routes: [
                  GoRoute(
                    path: 'sync',
                    builder: (context, state) => const SyncStatusScreen(),
                  ),
                  GoRoute(
                    path: 'printer',
                    builder: (context, state) => const PrinterSettingsScreen(),
                  ),
                  GoRoute(
                    path: 'error-codes',
                    builder: (context, state) => const ErrorCodesScreen(),
                  ),
                  GoRoute(
                    path: 'account/password',
                    builder: (context, state) => const ChangePasswordScreen(),
                  ),
                  GoRoute(
                    path: 'technicians',
                    builder: (context, state) => const TechniciansScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class AppRoutes {
  AppRoutes._();

  static const root = '/';
  static const signIn = '/sign-in';
  static const devicePending = '/device-pending';
  static const pos = '/pos';
  static const restaurantOrder = '/pos/order';
  static const menu = '/menu';
  static const transactions = '/transactions';
  static const expenses = '/expenses';
  static const settlement = '/expenses/settlement';
  static const settlementProducts = '/expenses/settlement/products';
  static const exchange = '/exchange';
  static const settings = '/settings';
  static const syncSettings = '/settings/sync';
  static const printerSettings = '/settings/printer';
  static const errorCodes = '/settings/error-codes';
  static const exchangeRates = exchange;
  static const changePassword = '/settings/account/password';
  static const technicians = '/settings/technicians';
}

bool _isAuthLocation(String location) {
  return location == AppRoutes.root || location == AppRoutes.signIn || location == AppRoutes.devicePending;
}
