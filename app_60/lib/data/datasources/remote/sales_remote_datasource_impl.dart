import '../../../core/services/network/apps_script_api_client.dart';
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

    return DateTime.parse(data['uploadedAt'] as String).toUtc();
  }
}
