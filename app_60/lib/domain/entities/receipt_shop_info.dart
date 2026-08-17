import 'package:equatable/equatable.dart';

/// Merchant block on receipts = logged-in user's displayName + phone.
class ReceiptShopInfo extends Equatable {
  /// Software brand — always printed above merchant block.
  static const softwareName = 'LUKICE POS';
  static const logoAsset = 'assets/brand/brand_mark.png';

  final String merchantName;
  final String merchantPhone;
  /// Staff line: displayName · 1号机
  final String staffLabel;

  const ReceiptShopInfo({
    this.merchantName = '',
    this.merchantPhone = '',
    this.staffLabel = '',
  });

  bool get hasMerchantName => merchantName.trim().isNotEmpty;

  bool get hasMerchantPhone => merchantPhone.trim().isNotEmpty;

  bool get hasStaffLabel => staffLabel.trim().isNotEmpty;

  @override
  List<Object?> get props => [merchantName, merchantPhone, staffLabel];
}
