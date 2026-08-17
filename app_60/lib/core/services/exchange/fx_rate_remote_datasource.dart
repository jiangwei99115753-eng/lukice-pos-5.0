import '../network/apps_script_api_client.dart';

class FxRemoteRates {
  final String businessDate;
  final Map<String, double> rates;
  final List<String> missing;
  final String fetchedAt;

  const FxRemoteRates({
    required this.businessDate,
    required this.rates,
    required this.missing,
    required this.fetchedAt,
  });

  factory FxRemoteRates.fromJson(Map<String, dynamic> json) {
    final rawRates = json['rates'];
    final rates = <String, double>{};
    if (rawRates is Map) {
      rawRates.forEach((key, value) {
        final n = value is num ? value.toDouble() : double.tryParse('$value');
        if (n != null && n > 0) {
          rates['$key'.toUpperCase()] = n;
        }
      });
    }
    final missing = <String>[];
    final rawMissing = json['missing'];
    if (rawMissing is List) {
      for (final item in rawMissing) {
        missing.add('$item'.toUpperCase());
      }
    }
    return FxRemoteRates(
      businessDate: '${json['businessDate'] ?? ''}',
      rates: rates,
      missing: missing,
      fetchedAt: '${json['fetchedAt'] ?? ''}',
    );
  }
}

class FxRateRemoteDatasource {
  final AppsScriptApiClient _apiClient;

  FxRateRemoteDatasource(this._apiClient);

  Future<FxRemoteRates> fetchGoogleRates({required String token}) async {
    final data = await _apiClient.post({
      'action': 'getFxRates',
      'token': token,
    });
    return FxRemoteRates.fromJson(data);
  }
}
