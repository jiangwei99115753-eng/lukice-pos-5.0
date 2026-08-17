import '../../domain/entities/product_entity.dart';
import '../../core/services/sales/lak_amount_input.dart';

class ProductModel extends ProductEntity {
  const ProductModel({
    required super.id,
    required super.categoryId,
    required super.name,
    required super.price,
    required super.sortOrder,
    required super.version,
    required super.updatedAt,
    super.sku,
    super.customPrice,
    super.imageUrl,
    super.note,
    super.requiresSettlement,
    super.supplierName,
    super.supplierCost,
    super.settlementSource,
    super.isStoppedSale,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id'] as String,
      categoryId: json['categoryId'] as String,
      name: json['name'] as String,
      sku: _optionalString(json['sku']),
      price: _asDouble(json['price']),
      customPrice: _optionalDouble(json['customPrice']),
      imageUrl: _optionalString(json['imageUrl']),
      note: _optionalString(json['note']),
      sortOrder: _asInt(json['sortOrder']),
      version: _asInt(json['version']),
      updatedAt: DateTime.parse(json['updatedAt'] as String).toUtc(),
      requiresSettlement: _asBool(json['requiresSettlement']),
      supplierName: _optionalString(json['supplierName']),
      supplierCost: _optionalDouble(json['supplierCost']),
      settlementSource: _optionalString(json['settlementSource']) ?? 'synced',
      isStoppedSale: _asBool(json['isStoppedSale']),
    );
  }

  factory ProductModel.fromEntity(ProductEntity entity) {
    return ProductModel(
      id: entity.id,
      categoryId: entity.categoryId,
      name: entity.name,
      sku: entity.sku,
      price: entity.price,
      customPrice: entity.customPrice,
      imageUrl: entity.imageUrl,
      note: entity.note,
      sortOrder: entity.sortOrder,
      version: entity.version,
      updatedAt: entity.updatedAt,
      requiresSettlement: entity.requiresSettlement,
      supplierName: entity.supplierName,
      supplierCost: entity.supplierCost,
      settlementSource: entity.settlementSource,
      isStoppedSale: entity.isStoppedSale,
    );
  }

  Map<String, Object?> toDatabase() {
    return {
      'id': id,
      'categoryId': categoryId,
      'name': name,
      'sku': sku,
      'price': price,
      'imageUrl': imageUrl,
      'note': note,
      'sortOrder': sortOrder,
      'version': version,
      'updatedAt': updatedAt.toUtc().toIso8601String(),
      'requiresSettlement': requiresSettlement ? 1 : 0,
      'supplierName': supplierName,
      'supplierCost': supplierCost,
    };
  }

  static int _asInt(Object? value) =>
      value is num ? value.toInt() : int.parse(value as String);

  static double _asDouble(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    final parsed = LakAmountInput.parseMoney(value);
    if (parsed == null) {
      throw FormatException('Invalid number', value);
    }
    return parsed;
  }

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
