import '../models/collection/collection_info.dart';
import '../models/collection/collection_stats.dart';
import '../models/collection/create_collection_request.dart';
import '../models/collection/load_state.dart';
import '../models/schema/field_schema.dart';
import '../transport/transport.dart';

/// Operations on Milvus collections.
class CollectionApi {
  final Transport _transport;

  CollectionApi(this._transport);

  /// Creates a new collection with the given schema and optional index params.
  ///
  /// When [request.indexParams] is non-empty the collection is auto-loaded.
  Future<void> createCollection(CreateCollectionRequest request) async {
    await _transport.post(
      '/v2/vectordb/collections/create',
      request.toJson(),
    );
  }

  /// Permanently drops a collection and all its data.
  Future<void> dropCollection(String name, {String? dbName}) async {
    await _transport.post('/v2/vectordb/collections/drop', {
      'collectionName': name,
      if (dbName != null) 'dbName': dbName,
    });
  }

  /// Returns full schema and status for [name].
  Future<CollectionInfo> describeCollection(
    String name, {
    String? dbName,
  }) async {
    final data = await _transport.post('/v2/vectordb/collections/describe', {
      'collectionName': name,
      if (dbName != null) 'dbName': dbName,
    });
    return CollectionInfo.fromJson(data as Map<String, dynamic>);
  }

  /// Lists the names of all collections in [dbName] (default database if null).
  Future<List<String>> listCollections({String? dbName}) async {
    final data = await _transport.post('/v2/vectordb/collections/list', {
      if (dbName != null) 'dbName': dbName,
    });
    return (data as List<dynamic>).cast<String>();
  }

  /// Returns `true` when a collection named [name] exists.
  Future<bool> hasCollection(String name, {String? dbName}) async {
    final names = await listCollections(dbName: dbName);
    return names.contains(name);
  }

  /// Loads [name] into memory so it can be searched or queried.
  Future<void> loadCollection(String name, {String? dbName}) async {
    await _transport.post('/v2/vectordb/collections/load', {
      'collectionName': name,
      if (dbName != null) 'dbName': dbName,
    });
  }

  /// Releases [name] from memory.
  Future<void> releaseCollection(String name, {String? dbName}) async {
    await _transport.post('/v2/vectordb/collections/release', {
      'collectionName': name,
      if (dbName != null) 'dbName': dbName,
    });
  }

  /// Returns row-count statistics for [name].
  Future<CollectionStats> getCollectionStats(
    String name, {
    String? dbName,
  }) async {
    final data = await _transport.post(
      '/v2/vectordb/collections/get_stats',
      {
        'collectionName': name,
        if (dbName != null) 'dbName': dbName,
      },
    );
    return CollectionStats.fromJson(data as Map<String, dynamic>);
  }

  /// Returns the current [LoadState] for [name].
  Future<LoadState> getLoadState(String name, {String? dbName}) async {
    final data = await _transport.post(
      '/v2/vectordb/collections/get_load_state',
      {
        'collectionName': name,
        if (dbName != null) 'dbName': dbName,
      },
    );
    final json = data as Map<String, dynamic>;
    return LoadState.fromValue(json['loadState'] as String);
  }

  /// Renames [oldName] to [newName].
  Future<void> renameCollection(
    String oldName,
    String newName, {
    String? dbName,
  }) async {
    await _transport.post('/v2/vectordb/collections/rename', {
      'collectionName': oldName,
      'newCollectionName': newName,
      if (dbName != null) 'dbName': dbName,
    });
  }

  /// Triggers a compaction job for [name] and returns the job ID.
  Future<String> compactCollection(String name, {String? dbName}) async {
    final data = await _transport.post('/v2/vectordb/collections/compact', {
      'collectionName': name,
      if (dbName != null) 'dbName': dbName,
    });
    final json = data as Map<String, dynamic>;
    return json['jobID'] as String;
  }

  /// Updates [properties] on [name].
  Future<void> alterCollectionProperties(
    String name,
    Map<String, dynamic> properties, {
    String? dbName,
  }) async {
    await _transport.post('/v2/vectordb/collections/alter_properties', {
      'collectionName': name,
      'properties': properties,
      if (dbName != null) 'dbName': dbName,
    });
  }

  /// Drops [propertyKeys] from [name], resetting them to server defaults
  /// (Requires Milvus >= 2.5).
  Future<void> dropCollectionProperties(
    String name,
    List<String> propertyKeys, {
    String? dbName,
  }) async {
    await _transport.post('/v2/vectordb/collections/drop_properties', {
      'collectionName': name,
      'propertyKeys': propertyKeys,
      if (dbName != null) 'dbName': dbName,
    });
  }

  /// Adds a new (typically nullable) [field] to an existing collection without
  /// recreating it (Requires Milvus >= 2.6).
  Future<void> addField(
    String collectionName,
    FieldSchema field, {
    String? dbName,
  }) async {
    // REST v2 `collections/fields/add` reads `nullable` (rather than
    // `isNullable` used by `collections/create`).
    final schemaJson = {
      ...field.toJson(),
      if (field.isNullable) 'nullable': true,
    };
    await _transport.post('/v2/vectordb/collections/fields/add', {
      'collectionName': collectionName,
      'schema': schemaJson,
      if (dbName != null) 'dbName': dbName,
    });
  }

  /// Triggers an asynchronous refresh job for an External Collection and
  /// returns the job ID (Requires Milvus >= 3.0).
  ///
  /// [externalSource] and [externalSpec] must either both be provided or both
  /// be omitted (in which case Milvus reuses the persisted collection config).
  Future<String> refreshExternalCollection(
    String collectionName, {
    String? externalSource,
    String? externalSpec,
    String? dbName,
  }) async {
    final data = await _transport.post(
      '/v2/vectordb/jobs/external_collection/refresh',
      {
        'collectionName': collectionName,
        if (externalSource != null) 'externalSource': externalSource,
        if (externalSpec != null) 'externalSpec': externalSpec,
        if (dbName != null) 'dbName': dbName,
      },
    );
    final json = data as Map<String, dynamic>;
    return (json['jobId'] ?? json['jobID'] ?? '').toString();
  }
}
