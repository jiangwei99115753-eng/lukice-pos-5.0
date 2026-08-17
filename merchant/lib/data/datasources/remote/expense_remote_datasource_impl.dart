import '../../../core/services/network/apps_script_api_client.dart';
import '../../models/expense_model.dart';
import '../interfaces/expense_datasource.dart';

class ExpenseRemoteDatasourceImpl implements ExpenseRemoteDatasource {
  final AppsScriptApiClient _apiClient;

  ExpenseRemoteDatasourceImpl(this._apiClient);

  @override
  Future<DateTime> uploadExpense({
    required String token,
    required ExpenseModel expense,
  }) async {
    final data = await _apiClient.post({
      'action': 'uploadExpense',
      'token': token,
      'expense': expense.toJson(),
    });

    return DateTime.parse(data['uploadedAt'] as String).toUtc();
  }
}
