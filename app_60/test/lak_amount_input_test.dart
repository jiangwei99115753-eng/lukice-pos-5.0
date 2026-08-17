import 'package:flutter_test/flutter_test.dart';
import 'package:lukice_pos/core/services/sales/lak_amount_input.dart';

void main() {
  test('short input expands by 1000 LAK', () {
    expect(LakAmountInput.parseToLak('15'), 15000);
    expect(LakAmountInput.parseToLak('5'), 5000);
    expect(LakAmountInput.parseToLak('15.5'), 15500);
  });

  test('format uses Kip symbol', () {
    expect(LakAmountInput.formatLak(15000), '₭15,000');
    expect(LakAmountInput.parseMoney('₭1,000,000'), 1000000);
  });
}
