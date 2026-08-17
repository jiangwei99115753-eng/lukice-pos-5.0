import '../../../core/services/network/apps_script_api_client.dart';

class BillingRemoteDatasource {
  final AppsScriptApiClient _apiClient;

  BillingRemoteDatasource(this._apiClient);

  /// Company full daily/monthly report (admin/accountant + primary only).
  Future<Map<String, dynamic>> downloadCompanyReport({
    required String token,
    required String period,
    String dateKey = '',
  }) async {
    final data = await _apiClient.post(
      {
        'action': 'downloadCompanyReport',
        'token': token,
        'period': period,
        if (dateKey.trim().isNotEmpty) 'dateKey': dateKey.trim(),
      },
      timeout: const Duration(seconds: 90),
    );
    return Map<String, dynamic>.from(data);
  }
}
