import 'package:flutter_test/flutter_test.dart';
import 'package:lukice_pos/core/l10n/app_locale.dart';
import 'package:lukice_pos/core/services/menu/menu_localized_text.dart';

void main() {
  test('resolves tagged multilingual menu cells', () {
    const raw = 'zh:热干面|en:Hot dry noodle|th:ก๋วยเตี๋ยวแห้งร้อน';
    expect(MenuLocalizedText.resolve(raw, AppLocale.zh), '热干面');
    expect(MenuLocalizedText.resolve(raw, AppLocale.en), 'Hot dry noodle');
    expect(MenuLocalizedText.resolve(raw, AppLocale.th), 'ก๋วยเตี๋ยวแห้งร้อน');
    expect(MenuLocalizedText.resolve(raw, AppLocale.lo), 'Hot dry noodle');
  });

  test('plain text stays unchanged', () {
    expect(MenuLocalizedText.resolve('川菜', AppLocale.th), '川菜');
    expect(MenuLocalizedText.parseMap('Room: deluxe'), isEmpty);
  });

  test('ko / fr / vi without tags default to English (no throw)', () {
    const raw = 'zh:热干面|en:Hot dry noodle|lo:ເຂົ້າຫມີ່ຮ້ອນ|th:ก๋วยเตี๋ยวแห้งร้อน';
    expect(MenuLocalizedText.resolve(raw, AppLocale.ko), 'Hot dry noodle');
    expect(MenuLocalizedText.resolve(raw, AppLocale.fr), 'Hot dry noodle');
    expect(MenuLocalizedText.resolve(raw, AppLocale.vi), 'Hot dry noodle');
  });

  test('malformed tagged text does not throw', () {
    expect(MenuLocalizedText.resolve(null, AppLocale.ko), '');
    expect(MenuLocalizedText.resolve('', AppLocale.fr), '');
    expect(() => MenuLocalizedText.resolve('zh:|en:', AppLocale.vi), returnsNormally);
    expect(() => MenuLocalizedText.resolve('|||', AppLocale.fr), returnsNormally);
  });

  test('searchBlob includes all variants', () {
    const raw = 'zh:热干面|en:Hot dry noodle';
    final blob = MenuLocalizedText.searchBlob(raw);
    expect(blob.contains('热干面'), isTrue);
    expect(blob.contains('hot dry noodle'), isTrue);
  });
}
