import 'package:meta/meta.dart';

/// Request to create a point-in-time snapshot of a collection
/// (Requires Milvus >= 3.0).
@immutable
class CreateSnapshotRequest {
  final String collectionName;
  final String snapshotName;
  final String description;

  /// Seconds to protect referenced segments from compaction (`0` = no protection).
  final int compactionProtectionSeconds;

  final String? dbName;

  const CreateSnapshotRequest({
    required this.collectionName,
    required this.snapshotName,
    this.description = '',
    this.compactionProtectionSeconds = 0,
    this.dbName,
  });

  Map<String, dynamic> toJson() => {
        'collectionName': collectionName,
        'snapshotName': snapshotName,
        if (description.isNotEmpty) 'description': description,
        if (compactionProtectionSeconds > 0)
          'compactionProtectionSeconds': compactionProtectionSeconds,
        if (dbName != null) 'dbName': dbName,
      };
}
