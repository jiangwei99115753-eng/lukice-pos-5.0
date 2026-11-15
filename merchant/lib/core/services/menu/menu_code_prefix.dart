import '../../../domain/entities/app_user_entity.dart';
import '../../../domain/entities/menu_snapshot_entity.dart';

/// Two-level menu codes: L1 `a`, L2 `a1`, product `a1000001`.
/// Permission string `a1+b` = codes matching prefix `a1` or `b`.
/// Entire General group (`a…`) is merchant-admin-only unless explicitly granted.
/// FX is an independent menu code `x` (not implied by empty / ALL dish whitelist).
class MenuCodePrefix {
  MenuCodePrefix._();

  /// General L1 letter (merchant-admin-gated group).
  static const generalPrefix = 'a';

  /// Independent FX / exchange menu code. Grant with `x` / `ALL+x` / `d+x`.
  static const fxPrefix = 'x';

  /// Codes belonging to General: `a`, `a1`, `a1000001`, `a2`, …
  /// Does not match two-letter scopes like `aa`.
  static final RegExp _generalCode = RegExp(r'^a(\d|$)');

  static final RegExp _fxCode = RegExp(r'^x(\d|$)');

  static List<String> parse(String? raw) {
    return (raw ?? '')
        .split(RegExp(r'[+,\s]+'))
        .map((value) => value.trim().toLowerCase())
        .where((value) => value.isNotEmpty)
        .toList(growable: false);
  }

  static bool matches(String code, String prefix) {
    final normalizedCode = code.trim().toLowerCase();
    final normalizedPrefix = prefix.trim().toLowerCase();
    if (normalizedCode.isEmpty || normalizedPrefix.isEmpty) {
      return false;
    }
    return normalizedCode == normalizedPrefix || normalizedCode.startsWith(normalizedPrefix);
  }

  /// Empty / ALL / * means unrestricted dish codes (not FX).
  static bool hasUnrestrictedDishAccess(Iterable<String> prefixes) {
    final list = prefixes
        .map((p) => p.trim().toLowerCase())
        .where((p) => p.isNotEmpty)
        .toList(growable: false);
    if (list.isEmpty) {
      return true;
    }
    return list.any((p) => p == '*' || p == 'all' || p == '__all__');
  }

  /// Sheet grant is prefix-forward only: `j1` → `j1` / `j1000001`, not parent `j`, not `j2`.
  /// L1 `j` is restaurant POS type, not a permission the client must reverse-match.
  static bool allows(String code, Iterable<String> prefixes) {
    final list = prefixes.toList(growable: false);
    if (hasUnrestrictedDishAccess(list)) {
      return true;
    }
    return list.any((prefix) => matches(code, prefix));
  }

  static bool isAdminOnlyCode(String code) {
    return _generalCode.hasMatch(code.trim().toLowerCase());
  }

  static bool isFxMenuCode(String code) {
    return _fxCode.hasMatch(code.trim().toLowerCase());
  }

  /// Explicit FX grant (`x` / `x1` / …). Empty whitelist does **not** include FX.
  static bool allowsFx(Iterable<String> prefixes) {
    return prefixes.any(isFxMenuCode);
  }

  static bool allowsFxForUser(AppUserEntity user) {
    if (user.isPosAdmin) {
      return true;
    }
    return allowsFx(parse(user.allowedMenuPrefixes));
  }

  /// Explicit General grant (`a` / `a1` / `a2`…).
  static bool allowsAdminOnly(String code, Iterable<String> prefixes) {
    return prefixes.any((prefix) {
      final p = prefix.trim().toLowerCase();
      if (!_generalCode.hasMatch(p)) {
        return false;
      }
      return matches(code, p);
    });
  }

  /// POS / super admin: full dish + FX.
  /// Merchant admin + empty/ALL whitelist: General (`a…`) included.
  /// Explicit prefixes (e.g. `j1+j3`) do **not** include General unless `a` is listed.
  /// FX (`x`) only if POS admin or explicit `x` in prefixes.
  /// Staff empty whitelist does **not** include General or FX.
  static bool allowsForUser(String code, AppUserEntity user) {
    if (user.isPosAdmin) {
      return true;
    }
    if (isFxMenuCode(code)) {
      return allowsFxForUser(user);
    }
    if (isAdminOnlyCode(code)) {
      final prefixes = parse(user.allowedMenuPrefixes);
      if (user.isMerchantAdmin && hasUnrestrictedDishAccess(prefixes)) {
        return true;
      }
      return allowsAdminOnly(code, prefixes);
    }
    return allows(code, parse(user.allowedMenuPrefixes));
  }

  /// Tourism / retail L1 letters `a`–`i` stay out of the restaurant floor.
  /// F&B starts at `j` (drinks) and includes cuisine groups `k`+ (川菜、泰菜…).
  static final RegExp _tourismOrRetailCode = RegExp(r'^[a-i](\d|$)');

  /// F&B L1 is [`j`] 餐饮. Product codes must be j1/j2/j3… + 6 digits.
  /// k–o kept so unsynced devices with old l/k cuisine codes still show on the floor.
  static const restaurantModePrefixes = ['j', 'k', 'l', 'm', 'n', 'o'];

  static bool allowsForRestaurantMode(String code) {
    final normalized = code.trim().toLowerCase();
    if (normalized.isEmpty || isFxMenuCode(normalized)) {
      return false;
    }
    if (!RegExp(r'^[a-z]').hasMatch(normalized)) {
      return false;
    }
    // F&B only: j (drinks) + cuisines k–o. Excludes tourism a–i AND unrelated lines (p=按摩, …).
    return restaurantModePrefixes.any((prefix) => matches(normalized, prefix));
  }

  /// Drop tourism / retail groups — keep drinks + all cuisine groups (j+).
  static MenuSnapshotEntity restaurantCatalog(MenuSnapshotEntity menu) {
    final restaurantGroups =
        menu.groups.where((g) => allowsForRestaurantMode(g.id)).toList(growable: false);
    final groupIds = restaurantGroups.map((g) => g.id).toSet();
    final restaurantCategories = menu.categories
        .where(
          (c) => groupIds.contains(c.groupId) || allowsForRestaurantMode(c.id),
        )
        .toList(growable: false);
    final categoryIds = restaurantCategories.map((c) => c.id).toSet();
    final restaurantProducts = menu.products
        .where(
          (p) => allowsForRestaurantMode(p.id) || categoryIds.contains(p.categoryId),
        )
        .toList(growable: false);
    return MenuSnapshotEntity(
      version: menu.version,
      syncedAt: menu.syncedAt,
      groups: restaurantGroups,
      categories: restaurantCategories,
      products: restaurantProducts,
      // Sheet/getMenu already authorized this catalog. Device UserMenu picks
      // (stale `l`) must not hide restaurant L1 `j`.
      selectedGroupIds: const <String>{},
      groupSalesQuantities: {
        for (final entry in menu.groupSalesQuantities.entries)
          if (groupIds.contains(entry.key)) entry.key: entry.value,
      },
    );
  }
}
