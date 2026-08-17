import 'package:equatable/equatable.dart';

import '../../../domain/entities/cart_item_entity.dart';

class PosState extends Equatable {
  final List<CartItemEntity> items;
  final String? selectedGroupId;
  final String? selectedCategoryId;
  final String searchQuery;
  final bool isCheckingOut;
  final String? error;
  final String? lastOrderNo;

  const PosState({
    this.items = const [],
    this.selectedGroupId,
    this.selectedCategoryId,
    this.searchQuery = '',
    this.isCheckingOut = false,
    this.error,
    this.lastOrderNo,
  });

  double get subtotal => items.fold(0, (total, item) => total + item.total);

  double get totalQuantity => items.fold(0, (total, item) => total + item.quantity);

  PosState copyWith({
    List<CartItemEntity>? items,
    String? selectedGroupId,
    String? selectedCategoryId,
    String? searchQuery,
    bool? isCheckingOut,
    String? error,
    String? lastOrderNo,
    bool clearSelectedGroup = false,
    bool clearSelectedCategory = false,
    bool clearError = false,
  }) {
    return PosState(
      items: items ?? this.items,
      selectedGroupId: clearSelectedGroup ? null : selectedGroupId ?? this.selectedGroupId,
      selectedCategoryId: clearSelectedCategory ? null : selectedCategoryId ?? this.selectedCategoryId,
      searchQuery: searchQuery ?? this.searchQuery,
      isCheckingOut: isCheckingOut ?? this.isCheckingOut,
      error: clearError ? null : error ?? this.error,
      lastOrderNo: lastOrderNo ?? this.lastOrderNo,
    );
  }

  @override
  List<Object?> get props => [
        items,
        selectedGroupId,
        selectedCategoryId,
        searchQuery,
        isCheckingOut,
        error,
        lastOrderNo,
      ];
}
