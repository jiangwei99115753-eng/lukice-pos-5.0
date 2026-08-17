import 'package:equatable/equatable.dart';

class RefundSaleParams extends Equatable {
  final String saleId;
  final String reason;

  const RefundSaleParams({
    required this.saleId,
    required this.reason,
  });

  @override
  List<Object?> get props => [saleId, reason];
}
