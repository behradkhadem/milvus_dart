import '../models/snapshot/create_snapshot_request.dart';
import '../models/snapshot/restore_snapshot_request.dart';
import '../models/snapshot/snapshot_info.dart';
import '../transport/transport.dart';

/// Point-in-time collection snapshot operations (Requires Milvus >= 3.0).
class SnapshotApi {
  final Transport _transport;

  SnapshotApi(this._transport);

  /// Creates a point-in-time read-only snapshot of a collection.
  Future<void> createSnapshot(CreateSnapshotRequest request) async {
    await _transport.post('/v2/vectordb/snapshots/create', request.toJson());
  }

  /// Drops an existing snapshot.
  Future<void> dropSnapshot(
    String collectionName,
    String snapshotName, {
    String? dbName,
  }) async {
    await _transport.post('/v2/vectordb/snapshots/drop', {
      'collectionName': collectionName,
      'snapshotName': snapshotName,
      if (dbName != null) 'dbName': dbName,
    });
  }

  /// Lists snapshot names for [collectionName] (or all snapshots when null).
  Future<List<String>> listSnapshots({
    String? collectionName,
    String? dbName,
  }) async {
    final data = await _transport.post('/v2/vectordb/snapshots/list', {
      if (collectionName != null) 'collectionName': collectionName,
      if (dbName != null) 'dbName': dbName,
    });
    if (data == null) return const [];
    if (data is List<dynamic>) return data.cast<String>();
    final map = data as Map<String, dynamic>;
    return (map['snapshots'] as List<dynamic>? ?? const []).cast<String>();
  }

  /// Returns metadata for [snapshotName] on [collectionName].
  Future<SnapshotInfo> describeSnapshot(
    String collectionName,
    String snapshotName, {
    String? dbName,
  }) async {
    final data = await _transport.post('/v2/vectordb/snapshots/describe', {
      'collectionName': collectionName,
      'snapshotName': snapshotName,
      if (dbName != null) 'dbName': dbName,
    });
    return SnapshotInfo.fromJson(data as Map<String, dynamic>);
  }

  /// Restores a snapshot into a new collection asynchronously and returns the job ID.
  Future<String> restoreSnapshot(RestoreSnapshotRequest request) async {
    final data = await _transport.post(
      '/v2/vectordb/snapshots/restore',
      request.toJson(),
    );
    final json = data as Map<String, dynamic>;
    return (json['jobId'] ?? json['jobID'] ?? '').toString();
  }
}
