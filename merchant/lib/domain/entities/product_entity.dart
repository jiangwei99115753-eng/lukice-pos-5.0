import 'package:equatable/equatable.dart';

class ProductEntity extends Equatable {
  final String id;
  final String categoryId;
  final String name;

  /// Product SKU / barcode for POS search and scanning (unique).
  final String? sku;
  final double price;
  final double? customPrice;
  final String? imageUrl;
  final String? note;
  final int sortOrder;
  final int version;
  final DateTime updatedAt;
  final bool requiresSettlement;
  final String? supplierName;
  final double? supplierCost;

  /// `auto` for the initial category rule, `manual` after a user decision,
  /// or `synced` when no local classification exists.
  final String settlementSource;

  /// Local stop-sale flag (this device + current user only).
  final bool isStoppedSale;

  const ProductEntity({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.price,
    required this.sortOrder,
    required this.version,
    required this.updatedAt,
    this.sku,
    this.customPrice,
    this.imageUrl,
    this.note,
    this.requiresSettlement = false,
    this.supplierName,
    this.supplierCost,
    this.settlementSource = 'synced',
    this.isStoppedSale = false,
  });

  double get effectivePrice => customPrice ?? price;

  bool get hasCustomPrice => customPrice != null;

  @override
  List<Object?> get props => [
        id,
        categoryId,
        name,
        sku,
        price,
        customPrice,
        imageUrl,
        note,
        sortOrder,
        version,
        updatedAt,
        requiresSettlement,
        supplierName,
        supplierCost,
        settlementSource,
        isStoppedSale,
      ];
}
