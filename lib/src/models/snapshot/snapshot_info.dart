import 'package:meta/meta.dart';

/// Metadata for a point-in-time collection snapshot (Requires Milvus >= 3.0).
@immutable
class SnapshotInfo {
  final String name;
  final String description;
  final String collectionName;
  final List<String> partitionNames;
  final int createTs;
  final String s3Location;

  const SnapshotInfo({
    required this.name,
    required this.collectionName,
    this.description = '',
    this.partitionNames = const [],
    this.createTs = 0,
    this.s3Location = '',
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'collectionName': collectionName,
        if (description.isNotEmpty) 'description': description,
        if (partitionNames.isNotEmpty) 'partitionNames': partitionNames,
        if (createTs != 0) 'createTs': createTs,
        if (s3Location.isNotEmpty) 's3Location': s3Location,
      };

  factory SnapshotInfo.fromJson(Map<String, dynamic> json) {
    return SnapshotInfo(
      name: (json['name'] ?? json['snapshotName'] ?? '') as String,
      description: json['description'] as String? ?? '',
      collectionName: json['collectionName'] as String? ?? '',
      partitionNames:
          (json['partitionNames'] as List<dynamic>? ?? const []).cast<String>(),
      createTs: (json['createTs'] as num?)?.toInt() ?? 0,
      s3Location: json['s3Location'] as String? ?? '',
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SnapshotInfo &&
          name == other.name &&
          description == other.description &&
          collectionName == other.collectionName &&
          createTs == other.createTs &&
          s3Location == other.s3Location &&
          _listEquals(partitionNames, other.partitionNames);

  @override
  int get hashCode => Object.hash(
        name,
        description,
        collectionName,
        createTs,
        s3Location,
        Object.hashAll(partitionNames),
      );

  static bool _listEquals<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
