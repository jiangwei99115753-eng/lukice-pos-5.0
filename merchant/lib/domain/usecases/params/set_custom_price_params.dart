import 'package:equatable/equatable.dart';

class SetCustomPriceParams extends Equatable {
  final String productId;
  final double? price;

  const SetCustomPriceParams({
    required this.productId,
    required this.price,
  });

  @override
  List<Object?> get props => [productId, price];
}
