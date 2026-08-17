import '../../domain/entities/sale_item_entity.dart';

class SaleItemModel extends SaleItemEntity {
  const SaleItemModel({
    required super.id,
    required super.service,
    required super.quantity,
    required super.price,
    required super.total,
    super.productId,
    super.note,
    super.requiresSettlement,
    super.supplierName,
    super.supplierCost,
  });

  factory SaleItemModel.fromJson(Map<String, dynamic> json) {
    return SaleItemModel(
      id: json['id'] as String,
      productId: _optionalString(json['productId']),
      service: json['service'] as String,
      quantity: _asDouble(json['quantity']),
      price: _asDouble(json['price']),
      total: _asDouble(json['total']),
      note: _optionalString(json['note']),
      requiresSettlement: _asBool(json['requiresSettlement']),
      supplierName: _optionalString(json['supplierName']),
      supplierCost: _optionalDouble(json['supplierCost']),
    );
  }

  factory SaleItemModel.fromEntity(SaleItemEntity entity) {
    return SaleItemModel(
      id: entity.id,
      productId: entity.productId,
      service: entity.service,
      quantity: entity.quantity,
      price: entity.price,
      total: entity.total,
      note: entity.note,
      requiresSettlement: entity.requiresSettlement,
      supplierName: entity.supplierName,
      supplierCost: entity.supplierCost,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'productId': productId,
      'service': service,
      'quantity': quantity,
      'price': price,
      'total': total,
      'note': note,
      'requiresSettlement': requiresSettlement,
      'supplierName': supplierName,
      'supplierCost': supplierCost,
    };
  }

  static double _asDouble(Object? value) => value is num ? value.toDouble() : double.parse(value as String);

  static double? _optionalDouble(Object? value) {
    if (value == null || value.toString().trim().isEmpty) {
      return null;
    }
    return _asDouble(value);
  }

  static String? _optionalString(Object? value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }

  static bool _asBool(Object? value) {
    if (value == true || value == 1) {
      return true;
    }
    if (value == false || value == 0 || value == null) {
      return false;
    }
    final s = value.toString().trim().toLowerCase();
    return s == 'true' || s == '1' || s == 'yes';
  }
}
