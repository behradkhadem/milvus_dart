import 'package:meta/meta.dart';

/// Metadata for an RBAC privilege group (Requires Milvus >= 2.5).
@immutable
class PrivilegeGroupInfo {
  final String groupName;
  final List<String> privileges;

  const PrivilegeGroupInfo({
    required this.groupName,
    this.privileges = const [],
  });

  Map<String, dynamic> toJson() => {
        'privilegeGroupName': groupName,
        'privileges': privileges,
      };

  factory PrivilegeGroupInfo.fromJson(Map<String, dynamic> json) {
    final rawPrivileges = json['privileges'];
    final List<String> parsedPrivileges;
    if (rawPrivileges is String) {
      // Milvus REST v2 returns privileges as a comma-separated string.
      parsedPrivileges = rawPrivileges
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    } else if (rawPrivileges is List<dynamic>) {
      parsedPrivileges = rawPrivileges.map((item) {
        if (item is String) return item;
        if (item is Map<String, dynamic>) {
          return (item['privilegeName'] ?? item['name'] ?? '') as String;
        }
        return item.toString();
      }).toList();
    } else {
      parsedPrivileges = const [];
    }

    return PrivilegeGroupInfo(
      groupName:
          (json['privilegeGroupName'] ?? json['groupName'] ?? '') as String,
      privileges: parsedPrivileges,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrivilegeGroupInfo &&
          groupName == other.groupName &&
          _listEquals(privileges, other.privileges);

  @override
  int get hashCode => Object.hash(groupName, Object.hashAll(privileges));

  static bool _listEquals<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
