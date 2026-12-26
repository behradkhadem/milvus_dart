import '../models/role/privilege_group_info.dart';
import '../transport/transport.dart';

/// RBAC privilege group management operations (Requires Milvus >= 2.5).
class PrivilegeGroupApi {
  final Transport _transport;

  PrivilegeGroupApi(this._transport);

  /// Creates a new privilege group named [groupName].
  Future<void> createPrivilegeGroup(String groupName) async {
    await _transport.post('/v2/vectordb/privilege_groups/create', {
      'privilegeGroupName': groupName,
    });
  }

  /// Drops an existing privilege group named [groupName].
  Future<void> dropPrivilegeGroup(String groupName) async {
    await _transport.post('/v2/vectordb/privilege_groups/drop', {
      'privilegeGroupName': groupName,
    });
  }

  /// Lists all privilege groups.
  Future<List<PrivilegeGroupInfo>> listPrivilegeGroups({String? dbName}) async {
    final data = await _transport.post('/v2/vectordb/privilege_groups/list', {
      if (dbName != null) 'dbName': dbName,
    });
    if (data == null) return const [];
    final list = data is List<dynamic>
        ? data
        : (data as Map<String, dynamic>)['privilegeGroups'] as List<dynamic>? ??
            const [];
    return list
        .map((e) => PrivilegeGroupInfo.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Adds [privileges] to [groupName].
  Future<void> addPrivilegesToGroup(
    String groupName,
    List<String> privileges,
  ) async {
    await _transport.post(
      '/v2/vectordb/privilege_groups/add_privileges_to_group',
      {
        'privilegeGroupName': groupName,
        'privileges': privileges,
      },
    );
  }

  /// Removes [privileges] from [groupName].
  Future<void> removePrivilegesFromGroup(
    String groupName,
    List<String> privileges,
  ) async {
    await _transport.post(
      '/v2/vectordb/privilege_groups/remove_privileges_from_group',
      {
        'privilegeGroupName': groupName,
        'privileges': privileges,
      },
    );
  }
}
