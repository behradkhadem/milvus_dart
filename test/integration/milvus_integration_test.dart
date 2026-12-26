@TestOn('vm')
library;

import 'dart:io';

import 'package:milvus_dart/milvus_dart.dart';
import 'package:test/test.dart';

/// Builds a [MilvusConfig] from environment variables, or returns `null` when
/// `MILVUS_HOST` is not set so integration tests skip cleanly in offline CI.
MilvusConfig? _integrationConfig() {
  final host = Platform.environment['MILVUS_HOST'];
  if (host == null || host.isEmpty) return null;

  final port = int.tryParse(Platform.environment['MILVUS_PORT'] ?? '') ?? 19530;
  final token = Platform.environment['MILVUS_TOKEN'];
  final useTls = Platform.environment['MILVUS_USE_TLS'] == 'true';
  final database = Platform.environment['MILVUS_DATABASE'] ?? 'default';

  return MilvusConfig(
    host: host,
    port: port,
    token: token?.isNotEmpty == true ? token : null,
    useTls: useTls,
    database: database,
  );
}

void main() {
  final config = _integrationConfig();
  if (config == null) {
    test('skipped (set MILVUS_HOST to run live integration tests)', () {});
    return;
  }

  for (final mode in ['rest', 'grpc']) {
    group('Live Milvus integration ($mode)', () {
      late MilvusClient client;
      late String collectionName;

      setUp(() {
        client =
            mode == 'grpc' ? MilvusClient.grpc(config) : MilvusClient(config);
        final ts = DateTime.now().millisecondsSinceEpoch;
        collectionName = 'milvus_dart_it_${mode}_$ts';
      });

      tearDown(() async {
        try {
          await client.collections.dropCollection(collectionName);
        } catch (_) {}
        await client.close();
      });

      test(
          'collection lifecycle, addField, dropCollectionProperties, partialUpdate',
          () async {
        await client.collections.createCollection(
          CreateCollectionRequest(
            collectionName: collectionName,
            schema: const CollectionSchema(
              enableDynamicField: true,
              fields: [
                FieldSchema(
                  fieldName: 'id',
                  dataType: DataType.int64,
                  isPrimaryKey: true,
                ),
                FieldSchema(
                  fieldName: 'title',
                  dataType: DataType.varChar,
                  elementTypeParams: {'max_length': 256},
                ),
                FieldSchema(
                  fieldName: 'embedding',
                  dataType: DataType.floatVector,
                  elementTypeParams: {'dim': 4},
                ),
              ],
            ),
            indexParams: const [
              IndexParams(
                fieldName: 'embedding',
                indexName: 'emb_idx',
                metricType: MetricType.cosine,
                indexType: IndexType.hnsw,
                params: {'M': 8, 'efConstruction': 64},
              ),
            ],
          ),
        );

        expect(
          await client.collections.hasCollection(collectionName),
          isTrue,
        );

        // Online schema evolution (Milvus >= 2.6)
        await client.collections.addField(
          collectionName,
          const FieldSchema(
            fieldName: 'note',
            dataType: DataType.varChar,
            isNullable: true,
            elementTypeParams: {'max_length': 256},
          ),
        );

        // Alter + drop collection properties
        await client.collections.alterCollectionProperties(
          collectionName,
          {'collection.ttl.seconds': 86400},
        );
        await client.collections.dropCollectionProperties(
          collectionName,
          ['collection.ttl.seconds'],
        );

        // Insert & partial upsert (Milvus >= 2.6)
        await client.entities.insert(
          InsertRequest(
            collectionName: collectionName,
            data: [
              {
                'id': 1,
                'title': 'Original title',
                'embedding': [0.1, 0.2, 0.3, 0.4],
              },
            ],
          ),
        );

        await client.entities.upsert(
          UpsertRequest(
            collectionName: collectionName,
            partialUpdate: true,
            data: [
              {'id': 1, 'note': 'Updated via partial upsert'},
            ],
          ),
        );

        final results = await client.search.search(
          SearchRequest(
            collectionName: collectionName,
            vectors: [
              [0.1, 0.2, 0.3, 0.4],
            ],
            annsField: 'embedding',
            limit: 5,
            outputFields: ['id', 'title', 'note'],
            consistencyLevel: 'Strong',
          ),
        );
        expect(results.first, isNotEmpty);
        expect(results.first.first.id, 1);
      });

      test('BM25 full-text search with FunctionSchema and SearchRequest.data',
          () async {
        await client.collections.createCollection(
          CreateCollectionRequest(
            collectionName: collectionName,
            schema: CollectionSchema(
              fields: const [
                FieldSchema(
                  fieldName: 'id',
                  dataType: DataType.int64,
                  isPrimaryKey: true,
                  autoId: true,
                ),
                FieldSchema(
                  fieldName: 'document',
                  dataType: DataType.varChar,
                  elementTypeParams: {
                    'max_length': 1024,
                    'enable_analyzer': true,
                  },
                ),
                FieldSchema(
                  fieldName: 'sparse_vec',
                  dataType: DataType.sparseFloatVector,
                ),
              ],
              functions: [
                FunctionSchema.bm25(
                  name: 'doc_bm25',
                  inputFieldName: 'document',
                  outputFieldName: 'sparse_vec',
                ),
              ],
            ),
            indexParams: const [
              IndexParams(
                fieldName: 'sparse_vec',
                indexName: 'sparse_bm25_idx',
                metricType: MetricType.bm25,
                indexType: IndexType.sparseInvertedIndex,
              ),
            ],
          ),
        );

        await client.entities.insert(
          InsertRequest(
            collectionName: collectionName,
            data: [
              {'document': 'Dart and Flutter vector search with Milvus'},
              {'document': 'Cooking pasta recipes for dinner'},
            ],
          ),
        );

        final hits = await client.search.search(
          SearchRequest(
            collectionName: collectionName,
            data: const ['Flutter vector search'],
            annsField: 'sparse_vec',
            limit: 2,
            outputFields: ['document'],
            consistencyLevel: 'Strong',
          ),
        );
        expect(hits.first, isNotEmpty);
        expect(
          hits.first.first.entity['document'],
          contains('Flutter'),
        );
      });

      test('privilege groups lifecycle (Milvus >= 2.5)', () async {
        final groupName = 'it_pg_${DateTime.now().millisecondsSinceEpoch}';
        try {
          await client.privilegeGroups.createPrivilegeGroup(groupName);
          await client.privilegeGroups.addPrivilegesToGroup(
            groupName,
            ['Query', 'Search'],
          );
          final groups = await client.privilegeGroups.listPrivilegeGroups();
          expect(groups.any((g) => g.groupName == groupName), isTrue);

          await client.privilegeGroups.removePrivilegesFromGroup(
            groupName,
            ['Search'],
          );
        } finally {
          try {
            await client.privilegeGroups.dropPrivilegeGroup(groupName);
          } catch (_) {}
        }
      });

      test('snapshot lifecycle (Milvus >= 3.0)', () async {
        final snapName = 'it_snap_${DateTime.now().millisecondsSinceEpoch}';
        await client.collections.createCollection(
          CreateCollectionRequest(
            collectionName: collectionName,
            schema: const CollectionSchema(
              fields: [
                FieldSchema(
                  fieldName: 'id',
                  dataType: DataType.int64,
                  isPrimaryKey: true,
                ),
                FieldSchema(
                  fieldName: 'vec',
                  dataType: DataType.floatVector,
                  elementTypeParams: {'dim': 4},
                ),
              ],
            ),
          ),
        );

        try {
          await client.snapshots.createSnapshot(
            CreateSnapshotRequest(
              collectionName: collectionName,
              snapshotName: snapName,
              description: 'integration test snapshot',
            ),
          );
          final listed = await client.snapshots.listSnapshots(
            collectionName: collectionName,
          );
          expect(listed, contains(snapName));

          final info = await client.snapshots.describeSnapshot(
            collectionName,
            snapName,
          );
          expect(info.name, snapName);
          expect(info.collectionName, collectionName);
        } finally {
          try {
            await client.snapshots.dropSnapshot(collectionName, snapName);
          } catch (_) {}
        }
      });
    });
  }
}
