import '../../../core/services/network/apps_script_api_client.dart';

class BookingRemoteDatasource {
  BookingRemoteDatasource(this._client);

  final AppsScriptApiClient _client;

  Future<List<Map<String, dynamic>>> listBookableProducts({
    required String token,
    String? fromDate,
  }) async {
    final data = await _client.post({
      'action': 'listBookableProducts',
      'token': token,
      if (fromDate != null) 'fromDate': fromDate,
    });
    final products = data['products'];
    if (products is! List) return const [];
    return products.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<Map<String, dynamic>> createBooking({
    required String token,
    required String productId,
    int qty = 1,
    int? slotId,
    String? pickupAddress,
    String? pickupAt,
    double? unitPrice,
    String? notes,
  }) async {
    return _client.post({
      'action': 'createBooking',
      'token': token,
      'productId': productId,
      'qty': qty,
      if (slotId != null) 'slotId': slotId,
      if (pickupAddress != null) 'pickupAddress': pickupAddress,
      if (pickupAt != null) 'pickupAt': pickupAt,
      if (unitPrice != null) 'unitPrice': unitPrice,
      if (notes != null) 'notes': notes,
    });
  }

  Future<List<Map<String, dynamic>>> listBookings({
    required String token,
    String scope = 'merchant',
    String? status,
  }) async {
    final data = await _client.post({
      'action': 'listBookings',
      'token': token,
      'scope': scope,
      if (status != null && status.isNotEmpty) 'status': status,
    });
    final orders = data['orders'];
    if (orders is! List) return const [];
    return orders.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<Map<String, dynamic>> cancelBooking({
    required String token,
    required String orderId,
  }) async {
    return _client.post({
      'action': 'cancelBooking',
      'token': token,
      'orderId': orderId,
    });
  }

  Future<Map<String, dynamic>> settleBooking({
    required String token,
    required String orderId,
  }) async {
    return _client.post({
      'action': 'settleBooking',
      'token': token,
      'orderId': orderId,
    });
  }

  Future<List<Map<String, dynamic>>> listSupplierProducts({
    required String token,
  }) async {
    final data = await _client.post({
      'action': 'listSupplierProducts',
      'token': token,
    });
    final products = data['products'];
    if (products is! List) return const [];
    return products.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> upsertSupplierProduct({
    required String token,
    required Map<String, dynamic> product,
  }) async {
    await _client.post({
      'action': 'upsertSupplierProduct',
      'token': token,
      ...product,
    });
  }

  Future<void> updateSupplierSettings({
    required String token,
    bool? printEnabled,
    bool? allowMerchantCancel,
  }) async {
    await _client.post({
      'action': 'updateSupplierSettings',
      'token': token,
      if (printEnabled != null) 'printEnabled': printEnabled,
      if (allowMerchantCancel != null) 'allowMerchantCancel': allowMerchantCancel,
    });
  }
}
