import '../../../core/services/network/apps_script_api_client.dart';
import '../../../domain/entities/settlement_entity.dart';
import '../../models/settlement_batch_model.dart';
import '../interfaces/settlement_datasource.dart';

class SettlementRemoteDatasourceImpl implements SettlementRemoteDatasource {
  final AppsScriptApiClient _apiClient;

  SettlementRemoteDatasourceImpl(this._apiClient);

  @override
  Future<List<OpenSettlementItemEntity>> listOpen({
    required String token,
    String? fromDate,
    String? toDate,
    String? supplierName,
    bool companyScope = false,
  }) async {
    final data = await _apiClient.post({
      'action': 'listOpenSettlements',
      'token': token,
      if (fromDate != null && fromDate.isNotEmpty) 'fromDate': fromDate,
      if (toDate != null && toDate.isNotEmpty) 'toDate': toDate,
      if (supplierName != null && supplierName.isNotEmpty) 'supplierName': supplierName,
      if (companyScope) 'companyScope': true,
    });
    final items = (data['items'] as List<dynamic>? ?? const []);
    return items.map((raw) {
      final json = Map<String, dynamic>.from(raw as Map);
      return OpenSettlementItemEntity(
        id: json['id'] as String,
        saleId: json['saleId'] as String? ?? '',
        saleItemId: json['saleItemId'] as String? ?? '',
        orderNo: json['orderNo'] as String? ?? '',
        saleNote: json['saleNote'] as String? ?? json['note'] as String?,
        productId: json['productId'] as String? ?? '',
        productName: json['productName'] as String? ?? '',
        qty: _asDouble(json['qty']),
        settledQty: _asDouble(json['settledQty']),
        remainQty: _asDouble(json['remainQty']),
        soldAt: json['soldAt'] as String? ?? '',
        supplierName: json['supplierName'] as String? ?? '',
        defaultCost: _asDouble(json['defaultCost']),
        remainAmount: _asDouble(json['remainAmount']),
        status: json['status'] as String? ?? 'open',
        userId: json['userId'] as String? ?? '',
      );
    }).toList(growable: false);
  }

  @override
  Future<Map<String, dynamic>> uploadSettlement({
    required String token,
    required SettlementBatchModel batch,
  }) async {
    return _apiClient.post({
      'action': 'uploadSettlement',
      'token': token,
      'settlement': {
        'id': batch.id,
        'userId': batch.userId,
        'deviceId': batch.deviceId,
        'settleDate': batch.settleDate,
        'paymentMethod': batch.paymentMethod,
        'supplierName': batch.supplierName,
        'note': batch.note,
        'createdAt': batch.createdAt.toUtc().toIso8601String(),
        'lines': batch.lines
            .map(
              (line) => {
                'id': '${batch.id}_${line.saleItemId}',
                'obligationId': line.obligationId,
                'saleId': line.saleId,
                'saleItemId': line.saleItemId,
                'settleQty': line.settleQty,
                'settleUnitPrice': line.settleUnitPrice,
                'settleAmount': line.settleAmount,
              },
            )
            .toList(growable: false),
      },
    });
  }

  static double _asDouble(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}
