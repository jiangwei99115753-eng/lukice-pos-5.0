import '../../../core/services/network/apps_script_api_client.dart';
import '../../../core/services/menu/menu_code_prefix.dart';
import '../../../core/services/menu/menu_sync_policy.dart';
import '../../../domain/entities/company_menu_member_entity.dart';
import '../../models/menu_snapshot_model.dart';
import '../interfaces/menu_datasource.dart';

class MenuRemoteDatasourceImpl implements MenuRemoteDatasource {
  final AppsScriptApiClient _apiClient;

  /// Full menu JSON + GAS 302 redirect; V1 / weak WiFi need longer than default 45s.
  static const _getMenuTimeout = Duration(seconds: 120);

  MenuRemoteDatasourceImpl(this._apiClient);

  @override
  Future<RemoteMenuBundle> fetchMenuBundle({
    required String token,
  }) async {
    final data = await _apiClient.post(
      {
        'action': 'getMenu',
        'token': token,
      },
      timeout: _getMenuTimeout,
    );

    final rawPrefixes = data['allowedMenuPrefixes'];
    final serverPrefixes = rawPrefixes is List
        ? rawPrefixes.map((value) => value.toString().trim().toLowerCase()).where((v) => v.isNotEmpty).toList(growable: false)
        : MenuCodePrefix.parse(rawPrefixes as String?);

    return RemoteMenuBundle(
      menu: MenuSnapshotModel.fromJson(data),
      serverAllowedMenuPrefixes: serverPrefixes,
    );
  }

  @override
  Future<MenuSnapshotModel> getMenu({
    required String token,
  }) async {
    return (await fetchMenuBundle(token: token)).menu;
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
