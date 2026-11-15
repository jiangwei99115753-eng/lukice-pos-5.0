import '../../../core/services/network/apps_script_api_client.dart';
import '../../../core/services/sync/sync_upload_policy.dart';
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

    return parseUploadedAt(data['uploadedAt']);
  }

  @override
  Future<List<ExpenseUploadResult>> uploadExpensesBatch({
    required String token,
    required List<ExpenseModel> expenses,
  }) async {
    if (expenses.isEmpty) {
      return const [];
    }
    try {
      final data = await _apiClient.post({
        'action': 'uploadExpensesBatch',
        'token': token,
        'expenses': expenses.map((expense) => expense.toJson()).toList(growable: false),
      });
      final raw = data['results'];
      if (raw is! List) {
        return const [];
      }
      return raw.map((row) {
        final map = Map<String, dynamic>.from(row as Map);
        final uploadedAtRaw = map['uploadedAt'];
        return ExpenseUploadResult(
          id: (map['id'] ?? '').toString(),
          uploadedAt: uploadedAtRaw == null || uploadedAtRaw.toString().isEmpty
              ? null
              : parseUploadedAt(uploadedAtRaw),
          duplicate: map['duplicate'] == true,
          error: map['error']?.toString(),
        );
      }).toList(growable: false);
    } on FormatException {
      final out = <ExpenseUploadResult>[];
      for (final expense in expenses) {
        try {
          final uploadedAt = await uploadExpense(token: token, expense: expense);
          out.add(ExpenseUploadResult(id: expense.id, uploadedAt: uploadedAt));
        } catch (error) {
          out.add(ExpenseUploadResult(id: expense.id, error: error.toString()));
        }
      }
      return out;
    }
  }
}
