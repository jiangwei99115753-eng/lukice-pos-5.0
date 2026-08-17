import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/menu/menu_code_prefix.dart';
import '../../../domain/entities/app_user_entity.dart';
import '../../providers/auth/auth_notifier.dart';

/// FX is an independent menu (code `x`), not implied by shop-admin role.
/// POS / super admin always; others need `x` / `ALL+x` / `d+x` in prefixes.
bool userCanAccessExchange(AppUserEntity? user) {
  if (user == null) return false;
  return MenuCodePrefix.allowsFxForUser(user);
}

final canAccessExchangeProvider = Provider<bool>((ref) {
  final user = ref.watch(authNotifierProvider).session?.user;
  return userCanAccessExchange(user);
});

/// Branch indices in [StatefulShellRoute] (exchange is always branch 4).
abstract final class MainNavBranches {
  static const pos = 0;
  static const menu = 1;
  static const transactions = 2;
  static const expenses = 3;
  static const exchange = 4;
  static const settings = 5;

  static List<int> visibleBranches({required bool showExchange}) {
    if (showExchange) {
      return const [pos, menu, transactions, expenses, exchange, settings];
    }
    return const [pos, menu, transactions, expenses, settings];
  }

  static int uiIndexForBranch(int branchIndex, {required bool showExchange}) {
    final list = visibleBranches(showExchange: showExchange);
    final i = list.indexOf(branchIndex);
    return i < 0 ? 0 : i;
  }

  static int branchForUiIndex(int uiIndex, {required bool showExchange}) {
    final list = visibleBranches(showExchange: showExchange);
    if (uiIndex < 0 || uiIndex >= list.length) return pos;
    return list[uiIndex];
  }
}
