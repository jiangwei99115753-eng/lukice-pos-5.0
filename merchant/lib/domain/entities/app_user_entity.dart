import 'package:equatable/equatable.dart';

/// How this merchant sells — UI shell, not menu permission.
enum PosMode {
  /// Instant cart checkout (tourism / retail). Default.
  retail,

  /// Open table → add items → close as one sale.
  restaurant;

  static PosMode fromJson(String? value) {
    return switch ((value ?? '').trim().toLowerCase()) {
      'restaurant' => PosMode.restaurant,
      _ => PosMode.retail,
    };
  }

  String get jsonValue {
    return switch (this) {
      PosMode.retail => 'retail',
      PosMode.restaurant => 'restaurant',
    };
  }
}

enum UserRole {
  superAdmin,
  posAdmin,
  admin,
  staff;

  static UserRole fromJson(String value) {
    return switch (value.trim().toLowerCase()) {
      'super_admin' || 'superadmin' => UserRole.superAdmin,
      'pos_admin' || 'posadmin' => UserRole.posAdmin,
      'admin' => UserRole.admin,
      _ => UserRole.staff,
    };
  }

  String get jsonValue {
    return switch (this) {
      UserRole.superAdmin => 'super_admin',
      UserRole.posAdmin => 'pos_admin',
      UserRole.admin => 'admin',
      UserRole.staff => 'staff',
    };
  }
}

class AppUserEntity extends Equatable {
  final String id;
  final String phone;
  final String displayName;
  final UserRole role;

  /// Menu code prefixes (`a1+b`). Empty = all dish groups.
  /// Super / POS admin always has full menu access regardless of this field.
  /// General (`a…`): shop admin + empty/ALL, or an explicit `a` / `a1` / `a2` grant.
  /// Explicit `j1+j3` does not include General.
  final String allowedMenuPrefixes;

  /// Selling workflow shell. Missing / unknown → [PosMode.retail].
  final PosMode posMode;

  /// Company owner user id when this account is staff under a company.
  final String ownerUserId;

  /// Job label e.g. 销售 / 会计.
  final String jobTitle;

  /// Extra device quota beyond the first machine (empty/0 on server = 0).
  final int maxExtraDevices;

  /// Extra staff seats under this company owner account.
  final int maxExtraStaff;

  /// 6.0: can switch to supplier shell when true.
  final bool canSupplier;

  /// Supplier dispatch: none | personal | company
  final String dispatchKind;

  final int dispatchCap;

  final bool allowMerchantCancel;

  final bool printEnabled;

  final String companyName;

  const AppUserEntity({
    required this.id,
    required this.phone,
    required this.displayName,
    required this.role,
    this.allowedMenuPrefixes = '',
    this.posMode = PosMode.retail,
    this.ownerUserId = '',
    this.jobTitle = '',
    this.maxExtraDevices = 0,
    this.maxExtraStaff = 0,
    this.canSupplier = false,
    this.dispatchKind = 'none',
    this.dispatchCap = 1,
    this.allowMerchantCancel = false,
    this.printEnabled = true,
    this.companyName = '',
  });

  /// POS / super admin: debug tools + full dish menu + FX tab.
  bool get isPosAdmin =>
      role == UserRole.superAdmin ||
      role == UserRole.posAdmin ||
      id == 'super-admin';

  /// Shop owner admin (Luckie Tour etc.). Not POS debug.
  bool get isMerchantAdmin => role == UserRole.admin && !isPosAdmin;

  /// Super / POS admin (and empty whitelist) can see/sell the entire dish menu.
  /// FX (`x`) is a separate menu and is not implied by an empty whitelist.
  bool get hasFullMenuAccess =>
      isPosAdmin || allowedMenuPrefixes.trim().isEmpty;

  bool get isRestaurantMode => posMode == PosMode.restaurant;

  bool get isCompanyOwner => ownerUserId.trim().isEmpty;

  /// Max approved devices = 1 + maxExtraDevices.
  int get maxDevicesAllowed => 1 + (maxExtraDevices < 0 ? 0 : maxExtraDevices);

  bool get isAdminOrAccountant {
    if (isPosAdmin || role == UserRole.admin) {
      return true;
    }
    final job = jobTitle.trim().toLowerCase();
    return job == '会计' || job == 'accountant' || job.contains('会计');
  }

  AppUserEntity copyWith({
    String? id,
    String? phone,
    String? displayName,
    UserRole? role,
    String? allowedMenuPrefixes,
    PosMode? posMode,
    String? ownerUserId,
    String? jobTitle,
    int? maxExtraDevices,
    int? maxExtraStaff,
    bool? canSupplier,
    String? dispatchKind,
    int? dispatchCap,
    bool? allowMerchantCancel,
    bool? printEnabled,
    String? companyName,
  }) {
    return AppUserEntity(
      id: id ?? this.id,
      phone: phone ?? this.phone,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      allowedMenuPrefixes: allowedMenuPrefixes ?? this.allowedMenuPrefixes,
      posMode: posMode ?? this.posMode,
      ownerUserId: ownerUserId ?? this.ownerUserId,
      jobTitle: jobTitle ?? this.jobTitle,
      maxExtraDevices: maxExtraDevices ?? this.maxExtraDevices,
      maxExtraStaff: maxExtraStaff ?? this.maxExtraStaff,
      canSupplier: canSupplier ?? this.canSupplier,
      dispatchKind: dispatchKind ?? this.dispatchKind,
      dispatchCap: dispatchCap ?? this.dispatchCap,
      allowMerchantCancel: allowMerchantCancel ?? this.allowMerchantCancel,
      printEnabled: printEnabled ?? this.printEnabled,
      companyName: companyName ?? this.companyName,
    );
  }

  @override
  List<Object?> get props => [
        id,
        phone,
        displayName,
        role,
        allowedMenuPrefixes,
        posMode,
        ownerUserId,
        jobTitle,
        maxExtraDevices,
        maxExtraStaff,
      ];
}
