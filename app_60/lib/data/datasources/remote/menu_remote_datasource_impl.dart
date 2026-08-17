import '../../../core/services/network/apps_script_api_client.dart';
import '../../../domain/entities/company_menu_member_entity.dart';
import '../../models/menu_snapshot_model.dart';
import '../interfaces/menu_datasource.dart';

class MenuRemoteDatasourceImpl implements MenuRemoteDatasource {
  final AppsScriptApiClient _apiClient;

  MenuRemoteDatasourceImpl(this._apiClient);

  @override
  Future<MenuSnapshotModel> getMenu({
    required String token,
  }) async {
    final data = await _apiClient.post({
      'action': 'getMenu',
      'token': token,
    });

    return MenuSnapshotModel.fromJson(data);
  }

  @override
  Future<void> saveSelectedGroups({
    required String token,
    required Set<String> groupIds,
    String targetUserId = '',
  }) async {
    await _apiClient.post({
      'action': 'saveMenuPreferences',
      'token': token,
      'groupIds': groupIds.toList(growable: false),
      if (targetUserId.trim().isNotEmpty) 'targetUserId': targetUserId.trim(),
    });
  }

  @override
  Future<List<CompanyMenuMemberEntity>> listCompanyMembers({
    required String token,
  }) async {
    final data = await _apiClient.post({
      'action': 'listCompanyMembers',
      'token': token,
    });
    final raw = data['members'];
    if (raw is! List) {
      return const [];
    }
    return raw
        .whereType<Map>()
        .map((row) => CompanyMenuMemberEntity.fromJson(Map<String, dynamic>.from(row)))
        .where((m) => m.id.isNotEmpty)
        .toList(growable: false);
  }
}
