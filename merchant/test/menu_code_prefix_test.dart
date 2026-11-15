import 'package:flutter_test/flutter_test.dart';
import 'package:lukice_pos/core/services/menu/menu_code_prefix.dart';
import 'package:lukice_pos/domain/entities/app_user_entity.dart';

void main() {
  test('parse splits + , and whitespace', () {
    expect(MenuCodePrefix.parse('a1+b'), ['a1', 'b']);
    expect(MenuCodePrefix.parse('j1, d'), ['j1', 'd']);
    expect(MenuCodePrefix.parse('  a1  b1  '), ['a1', 'b1']);
    expect(MenuCodePrefix.parse(''), isEmpty);
    expect(MenuCodePrefix.parse(null), isEmpty);
  });

  test('matches prefix rules', () {
    expect(MenuCodePrefix.matches('b1000001', 'b'), isTrue);
    expect(MenuCodePrefix.matches('b1', 'b'), isTrue);
    expect(MenuCodePrefix.matches('b', 'b'), isTrue);
    expect(MenuCodePrefix.matches('a1000001', 'a1'), isTrue);
    expect(MenuCodePrefix.matches('a2', 'a1'), isFalse);
    expect(MenuCodePrefix.matches('a2000001', 'a1'), isFalse);
  });

  test('allows: empty prefixes mean all', () {
    expect(MenuCodePrefix.allows('j1000001', const []), isTrue);
    expect(MenuCodePrefix.allows('j1000001', ['j1']), isTrue);
    expect(MenuCodePrefix.allows('d1000001', ['j1']), isFalse);
    expect(MenuCodePrefix.allows('d1000001', ['j1', 'd']), isTrue);
  });

  test('super admin always has full menu access', () {
    const superAdmin = AppUserEntity(
      id: 'super-admin',
      phone: '99115753',
      displayName: 'Super Admin',
      role: UserRole.superAdmin,
      allowedMenuPrefixes: 'j1', // even if set, still full access
    );
    expect(superAdmin.hasFullMenuAccess, isTrue);
    expect(MenuCodePrefix.allowsForUser('d1000001', superAdmin), isTrue);
    expect(MenuCodePrefix.allowsForUser('a1000001', superAdmin), isTrue);
    expect(MenuCodePrefix.allowsForUser('a2000001', superAdmin), isTrue);

    const staff = AppUserEntity(
      id: 'u1',
      phone: '100',
      displayName: 'Staff',
      role: UserRole.staff,
      allowedMenuPrefixes: 'j1',
    );
    expect(staff.hasFullMenuAccess, isFalse);
    expect(MenuCodePrefix.allowsForUser('j1000001', staff), isTrue);
    expect(MenuCodePrefix.allowsForUser('d1000001', staff), isFalse);
  });

  test('General a… gated to admin or explicit a/a1/a2 grant', () {
    const admin = AppUserEntity(
      id: 'admin1',
      phone: '200',
      displayName: 'Admin',
      role: UserRole.admin,
      allowedMenuPrefixes: '',
    );
    expect(MenuCodePrefix.allowsForUser('a2000001', admin), isTrue);
    expect(MenuCodePrefix.allowsForUser('a1000001', admin), isTrue);

    const staffFull = AppUserEntity(
      id: 'u2',
      phone: '201',
      displayName: 'Staff full',
      role: UserRole.staff,
      allowedMenuPrefixes: '',
    );
    // Empty whitelist = all non-General; General (a…) still gated.
    expect(MenuCodePrefix.allowsForUser('d1000001', staffFull), isTrue);
    expect(MenuCodePrefix.allowsForUser('a1000001', staffFull), isFalse);
    expect(MenuCodePrefix.allowsForUser('a2000001', staffFull), isFalse);
    expect(MenuCodePrefix.allowsForUser('a2', staffFull), isFalse);
    expect(MenuCodePrefix.allowsForUser('a', staffFull), isFalse);

    const staffWithA = AppUserEntity(
      id: 'u3',
      phone: '202',
      displayName: 'Staff A',
      role: UserRole.staff,
      allowedMenuPrefixes: 'a',
    );
    expect(MenuCodePrefix.allowsForUser('a1000001', staffWithA), isTrue);
    expect(MenuCodePrefix.allowsForUser('a2000001', staffWithA), isTrue);

    const staffGrantedA1 = AppUserEntity(
      id: 'u4',
      phone: '203',
      displayName: 'Staff a1',
      role: UserRole.staff,
      allowedMenuPrefixes: 'a1',
    );
    expect(MenuCodePrefix.allowsForUser('a1000001', staffGrantedA1), isTrue);
    expect(MenuCodePrefix.allowsForUser('a2000001', staffGrantedA1), isFalse);

    const staffGrantedA2 = AppUserEntity(
      id: 'u5',
      phone: '204',
      displayName: 'Staff a2',
      role: UserRole.staff,
      allowedMenuPrefixes: 'd+a2',
    );
    expect(MenuCodePrefix.allowsForUser('a2000001', staffGrantedA2), isTrue);
    expect(MenuCodePrefix.allowsForUser('a1000001', staffGrantedA2), isFalse);
    expect(MenuCodePrefix.allowsForUser('d1000001', staffGrantedA2), isTrue);

    const shopAdminLj = AppUserEntity(
      id: 'm-lj',
      phone: '2023392228',
      displayName: 'Thai restaurant',
      role: UserRole.admin,
      allowedMenuPrefixes: 'l+j',
    );
    expect(MenuCodePrefix.allowsForUser('l1000001', shopAdminLj), isTrue);
    expect(MenuCodePrefix.allowsForUser('j1000001', shopAdminLj), isTrue);
    expect(MenuCodePrefix.allowsForUser('a1000001', shopAdminLj), isFalse);
    expect(MenuCodePrefix.allowsForUser('a', shopAdminLj), isFalse);
    expect(MenuCodePrefix.allowsForUser('d1000001', shopAdminLj), isFalse);

    const thai50 = AppUserEntity(
      id: 'm-j1j3',
      phone: '2023392228',
      displayName: 'Thai restaurant 5.0',
      role: UserRole.admin,
      allowedMenuPrefixes: 'j1+j3',
    );
    expect(MenuCodePrefix.allowsForUser('j1000001', thai50), isTrue);
    expect(MenuCodePrefix.allowsForUser('j3000001', thai50), isTrue);
    expect(MenuCodePrefix.allowsForUser('j3', thai50), isTrue);
    expect(MenuCodePrefix.allowsForUser('j', thai50), isFalse);
    expect(MenuCodePrefix.allows('j', const ['j1', 'j3']), isFalse);
    expect(MenuCodePrefix.allowsForUser('l1000001', thai50), isFalse);
    expect(MenuCodePrefix.allowsForUser('j2000001', thai50), isFalse);

    const shopAdminAll = AppUserEntity(
      id: 'm-all',
      phone: '2094184265',
      displayName: 'Shop ALL',
      role: UserRole.admin,
      allowedMenuPrefixes: 'ALL',
    );
    expect(MenuCodePrefix.allowsForUser('a1000001', shopAdminAll), isTrue);
    expect(MenuCodePrefix.allowsForUser('l1000001', shopAdminAll), isTrue);
  });

  test('FX x is independent menu; not implied by shop admin or empty/ALL', () {
    const posAdmin = AppUserEntity(
      id: 'super-admin',
      phone: '99115753',
      displayName: 'POS',
      role: UserRole.superAdmin,
    );
    expect(posAdmin.isPosAdmin, isTrue);
    expect(MenuCodePrefix.allowsFxForUser(posAdmin), isTrue);

    const shopAdmin = AppUserEntity(
      id: 'm1',
      phone: '2094184265',
      displayName: 'Shop',
      role: UserRole.admin,
      allowedMenuPrefixes: '',
    );
    expect(shopAdmin.isMerchantAdmin, isTrue);
    expect(shopAdmin.isPosAdmin, isFalse);
    expect(MenuCodePrefix.allowsFxForUser(shopAdmin), isFalse);
    expect(MenuCodePrefix.allowsForUser('d1000001', shopAdmin), isTrue);
    expect(MenuCodePrefix.allowsForUser('x', shopAdmin), isFalse);

    const staffFx = AppUserEntity(
      id: 's1',
      phone: '300',
      displayName: 'FX staff',
      role: UserRole.staff,
      allowedMenuPrefixes: 'd+x',
    );
    expect(MenuCodePrefix.allowsFxForUser(staffFx), isTrue);
    expect(MenuCodePrefix.allowsForUser('d1000001', staffFx), isTrue);
    expect(MenuCodePrefix.allowsForUser('j1000001', staffFx), isFalse);

    const allPlusFx = AppUserEntity(
      id: 's2',
      phone: '301',
      displayName: 'All+FX',
      role: UserRole.staff,
      allowedMenuPrefixes: 'ALL+x',
    );
    expect(MenuCodePrefix.allowsFxForUser(allPlusFx), isTrue);
    expect(MenuCodePrefix.allowsForUser('j1000001', allPlusFx), isTrue);
  });

  test('restaurant mode keeps F&B (j+) and excludes tourism a-i', () {
    expect(MenuCodePrefix.allowsForRestaurantMode('k'), isTrue);
    expect(MenuCodePrefix.allowsForRestaurantMode('k1'), isTrue);
    expect(MenuCodePrefix.allowsForRestaurantMode('k1000001'), isTrue);
    expect(MenuCodePrefix.allowsForRestaurantMode('j1000001'), isTrue);
    expect(MenuCodePrefix.allowsForRestaurantMode('l1000001'), isTrue); // Thai
    expect(MenuCodePrefix.allowsForRestaurantMode('m1000001'), isTrue); // BBQ
    expect(MenuCodePrefix.allowsForRestaurantMode('n1000001'), isTrue); // Lao
    expect(MenuCodePrefix.allowsForRestaurantMode('o1000001'), isTrue); // French
    expect(MenuCodePrefix.allowsForRestaurantMode('c1000001'), isFalse);
    expect(MenuCodePrefix.allowsForRestaurantMode('d1000001'), isFalse);
    expect(MenuCodePrefix.allowsForRestaurantMode('a1000001'), isFalse);
    expect(MenuCodePrefix.allowsForRestaurantMode('i1000001'), isFalse);
    expect(MenuCodePrefix.allowsForRestaurantMode('p1000001'), isFalse);
    expect(MenuCodePrefix.allowsForRestaurantMode('p1'), isFalse);
    expect(MenuCodePrefix.allowsForRestaurantMode('x'), isFalse);
  });
}
