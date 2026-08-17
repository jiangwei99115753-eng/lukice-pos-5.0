import '../../../core/services/network/apps_script_api_client.dart';
import '../../models/fx_exchange_model.dart';

class FxExchangeRemoteDatasource {
  final AppsScriptApiClient _apiClient;

  FxExchangeRemoteDatasource(this._apiClient);

  Future<DateTime> uploadExchange({
    required String token,
    required FxExchangeModel exchange,
  }) async {
    final data = await _apiClient.post({
      'action': 'uploadFxExchange',
      'token': token,
      'exchange': exchange.toJson(),
    });
    final uploadedAt = data['uploadedAt'];
    if (uploadedAt is String && uploadedAt.isNotEmpty) {
      return DateTime.tryParse(uploadedAt)?.toUtc() ?? DateTime.now().toUtc();
    }
    return DateTime.now().toUtc();
  }
}
