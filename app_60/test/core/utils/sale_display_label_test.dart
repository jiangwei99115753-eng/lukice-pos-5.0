import 'package:flutter_test/flutter_test.dart';
import 'package:lukice_pos/core/utils/sale_display_label.dart';

void main() {
  group('SaleDisplayLabel.tableFromNote', () {
    test('parses English / Chinese / Lao table notes', () {
      expect(SaleDisplayLabel.tableFromNote('Table 5'), '5');
      expect(SaleDisplayLabel.tableFromNote('桌 A1'), 'A1');
      expect(SaleDisplayLabel.tableFromNote('ໂຕະ 12'), '12');
      expect(SaleDisplayLabel.tableFromNote('VIP · 桌 3'), '3');
    });

    test('format uses table when present', () {
      expect(
        SaleDisplayLabel.format(orderNo: '20260807-0012', note: '桌 3'),
        '3--0012',
      );
      expect(
        SaleDisplayLabel.format(orderNo: '20260807-0012', note: null),
        '0012',
      );
    });

    test('itemsSummary joins names', () {
      expect(SaleDisplayLabel.itemsSummary(['炒饭', '汤']), '炒饭、汤');
      expect(
        SaleDisplayLabel.itemsSummary(['a', 'b', 'c', 'd'], maxNames: 3),
        'a、b、c…',
      );
    });
  });
}
