import '../../../core/services/network/apps_script_api_client.dart';
import '../../../core/services/sync/sync_upload_policy.dart';
import '../../models/sale_model.dart';
import '../interfaces/sales_datasource.dart';

class SalesRemoteDatasourceImpl implements SalesRemoteDatasource {
  final AppsScriptApiClient _apiClient;

  SalesRemoteDatasourceImpl(this._apiClient);

  @override
  Future<DateTime> uploadSale({
    required String token,
    required SaleModel sale,
  }) async {
    final data = await _apiClient.post({
      'action': 'uploadSale',
      'token': token,
      'sale': sale.toJson(),
    });

    return parseUploadedAt(data['uploadedAt']);
  }

  @override
  Future<List<SaleUploadResult>> uploadSalesBatch({
    required String token,
    required List<SaleModel> sales,
  }) async {
    if (sales.isEmpty) {
      return const [];
    }
    try {
      final data = await _apiClient.post({
        'action': 'uploadSalesBatch',
        'token': token,
        'sales': sales.map((sale) => sale.toJson()).toList(growable: false),
      });
      final raw = data['results'];
      if (raw is! List) {
        return const [];
      }
      return raw.map((row) {
        final map = Map<String, dynamic>.from(row as Map);
        final uploadedAtRaw = map['uploadedAt'];
        return SaleUploadResult(
          id: (map['id'] ?? '').toString(),
          uploadedAt: uploadedAtRaw == null || uploadedAtRaw.toString().isEmpty
              ? null
              : parseUploadedAt(uploadedAtRaw),
          duplicate: map['duplicate'] == true,
          error: map['error']?.toString(),
        );
      }).toList(growable: false);
    } on FormatException {
      final out = <SaleUploadResult>[];
      for (final sale in sales) {
        try {
          final uploadedAt = await uploadSale(token: token, sale: sale);
          out.add(SaleUploadResult(id: sale.id, uploadedAt: uploadedAt));
        } catch (error) {
          out.add(SaleUploadResult(id: sale.id, error: error.toString()));
        }
      }
      return out;
    }
  }
}
