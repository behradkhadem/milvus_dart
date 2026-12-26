import 'package:meta/meta.dart';

/// Request to restore a snapshot into a new collection
/// (Requires Milvus >= 3.0).
@immutable
class RestoreSnapshotRequest {
  final String sourceCollectionName;
  final String targetCollectionName;
  final String snapshotName;
  final String? sourceDbName;
  final String? targetDbName;

  /// When `true`, rewrites data via import into the target collection.
  final bool rewriteData;

  const RestoreSnapshotRequest({
    required this.sourceCollectionName,
    required this.targetCollectionName,
    required this.snapshotName,
    this.sourceDbName,
    this.targetDbName,
    this.rewriteData = false,
  });

  Map<String, dynamic> toJson() => {
        'sourceCollectionName': sourceCollectionName,
        'targetCollectionName': targetCollectionName,
        'snapshotName': snapshotName,
        if (sourceDbName != null) 'sourceDbName': sourceDbName,
        if (targetDbName != null) 'targetDbName': targetDbName,
        if (rewriteData) 'rewriteData': true,
      };
}
