@TestOn('vm')
library;

import 'dart:convert';

import 'package:fixnum/fixnum.dart';
import 'package:grpc/grpc.dart';
import 'package:milvus_dart/milvus_dart.dart';
import 'package:milvus_dart/src/proto/common.pb.dart' as cmn;
import 'package:milvus_dart/src/proto/milvus.pb.dart' as mv;
import 'package:milvus_dart/src/proto/milvus.pbgrpc.dart' as grpc_gen;
import 'package:milvus_dart/src/proto/schema.pb.dart' as sch;
import 'package:milvus_dart/src/proto/schema.pbenum.dart' as sch_enum;
import 'package:milvus_dart/src/transport/grpc_transport.dart';
import 'package:test/test.dart';

/// A configurable in-process Milvus gRPC server. Only the RPCs exercised by
/// these tests are overridden; [noSuchMethod] absorbs the rest so the 100+
/// abstract methods of [grpc_gen.MilvusServiceBase] need not be implemented.
class FakeMilvusService extends grpc_gen.MilvusServiceBase {
  // Captured requests / metadata for outgoing-path assertions.
  Map<String, String>? lastMetadata;
  String? lastDbName;
  mv.CreateCollectionRequest? lastCreateCollection;
  mv.CreateIndexRequest? lastCreateIndex;
  mv.SearchRequest? lastSearch;
  mv.AddCollectionFieldRequest? lastAddField;
  mv.AlterCollectionRequest? lastAlterCollection;
  mv.UpsertRequest? lastUpsert;
  mv.OperatePrivilegeGroupRequest? lastOperatePrivilegeGroup;
  mv.CreateSnapshotRequest? lastCreateSnapshot;
  mv.RestoreSnapshotRequest? lastRestoreSnapshot;
  mv.RefreshExternalCollectionRequest? lastRefreshExternal;

  // Configurable responses.
  List<String> collections = const [];
  int statusCode = 0;
  sch.CollectionSchema? describeSchema;
  bool hasPartitionValue = false;
  sch.SearchResultData? searchResults;

  cmn.Status get _status => cmn.Status(code: statusCode);

  @override
  Future<mv.ShowCollectionsResponse> showCollections(
    ServiceCall call,
    mv.ShowCollectionsRequest request,
  ) async {
    lastMetadata = call.clientMetadata;
    lastDbName = request.dbName;
    return mv.ShowCollectionsResponse(
      status: _status,
      collectionNames: collections,
    );
  }

  @override
  Future<cmn.Status> createCollection(
    ServiceCall call,
    mv.CreateCollectionRequest request,
  ) async {
    lastCreateCollection = request;
    return _status;
  }

  @override
  Future<cmn.Status> createIndex(
    ServiceCall call,
    mv.CreateIndexRequest request,
  ) async {
    lastCreateIndex = request;
    return _status;
  }

  @override
  Future<cmn.Status> loadCollection(
    ServiceCall call,
    mv.LoadCollectionRequest request,
  ) async =>
      _status;

  @override
  Future<mv.DescribeCollectionResponse> describeCollection(
    ServiceCall call,
    mv.DescribeCollectionRequest request,
  ) async {
    return mv.DescribeCollectionResponse(
      status: _status,
      collectionName: request.collectionName,
      schema: describeSchema ?? sch.CollectionSchema(),
    );
  }

  @override
  Future<mv.BoolResponse> hasPartition(
    ServiceCall call,
    mv.HasPartitionRequest request,
  ) async {
    return mv.BoolResponse(status: _status, value: hasPartitionValue);
  }

  @override
  Future<mv.SearchResults> search(
    ServiceCall call,
    mv.SearchRequest request,
  ) async {
    lastSearch = request;
    return mv.SearchResults(
      status: _status,
      results: searchResults ?? sch.SearchResultData(),
    );
  }

  @override
  Future<cmn.Status> addCollectionField(
    ServiceCall call,
    mv.AddCollectionFieldRequest request,
  ) async {
    lastAddField = request;
    return _status;
  }

  @override
  Future<cmn.Status> alterCollection(
    ServiceCall call,
    mv.AlterCollectionRequest request,
  ) async {
    lastAlterCollection = request;
    return _status;
  }

  @override
  Future<mv.MutationResult> upsert(
    ServiceCall call,
    mv.UpsertRequest request,
  ) async {
    lastUpsert = request;
    return mv.MutationResult(
      status: _status,
      upsertCnt: Int64(request.numRows),
    );
  }

  @override
  Future<cmn.Status> createPrivilegeGroup(
    ServiceCall call,
    mv.CreatePrivilegeGroupRequest request,
  ) async =>
      _status;

  @override
  Future<cmn.Status> dropPrivilegeGroup(
    ServiceCall call,
    mv.DropPrivilegeGroupRequest request,
  ) async =>
      _status;

  @override
  Future<mv.ListPrivilegeGroupsResponse> listPrivilegeGroups(
    ServiceCall call,
    mv.ListPrivilegeGroupsRequest request,
  ) async {
    return mv.ListPrivilegeGroupsResponse(
      status: _status,
      privilegeGroups: [
        mv.PrivilegeGroupInfo(
          groupName: 'readers',
          privileges: [mv.PrivilegeEntity(name: 'Query')],
        ),
      ],
    );
  }

  @override
  Future<cmn.Status> operatePrivilegeGroup(
    ServiceCall call,
    mv.OperatePrivilegeGroupRequest request,
  ) async {
    lastOperatePrivilegeGroup = request;
    return _status;
  }

  @override
  Future<cmn.Status> createSnapshot(
    ServiceCall call,
    mv.CreateSnapshotRequest request,
  ) async {
    lastCreateSnapshot = request;
    return _status;
  }

  @override
  Future<cmn.Status> dropSnapshot(
    ServiceCall call,
    mv.DropSnapshotRequest request,
  ) async =>
      _status;

  @override
  Future<mv.ListSnapshotsResponse> listSnapshots(
    ServiceCall call,
    mv.ListSnapshotsRequest request,
  ) async {
    return mv.ListSnapshotsResponse(
      status: _status,
      snapshots: ['snap_1'],
    );
  }

  @override
  Future<mv.DescribeSnapshotResponse> describeSnapshot(
    ServiceCall call,
    mv.DescribeSnapshotRequest request,
  ) async {
    return mv.DescribeSnapshotResponse(
      status: _status,
      name: request.name,
      collectionName: request.collectionName,
      description: 'daily',
      partitionNames: ['_default'],
      createTs: Int64(12345),
    );
  }

  @override
  Future<mv.RestoreSnapshotResponse> restoreSnapshot(
    ServiceCall call,
    mv.RestoreSnapshotRequest request,
  ) async {
    lastRestoreSnapshot = request;
    return mv.RestoreSnapshotResponse(status: _status, jobId: Int64(77));
  }

  @override
  Future<mv.RefreshExternalCollectionResponse> refreshExternalCollection(
    ServiceCall call,
    mv.RefreshExternalCollectionRequest request,
  ) async {
    lastRefreshExternal = request;
    return mv.RefreshExternalCollectionResponse(
      status: _status,
      jobId: Int64(88),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeMilvusService service;
  late Server server;
  late int port;

  setUp(() async {
    service = FakeMilvusService();
    server = Server.create(services: [service]);
    await server.serve(port: 0);
    port = server.port!;
  });

  tearDown(() async {
    await server.shutdown();
  });

  GrpcTransport transport({String? token, String database = 'default'}) {
    return GrpcTransport(
      MilvusConfig(
        host: 'localhost',
        port: port,
        token: token,
        database: database,
      ),
    );
  }

  MilvusClient client({String? token, String database = 'default'}) {
    return MilvusClient.withTransport(
      transport(token: token, database: database),
    );
  }

  group('authentication', () {
    test('sends the token base64-encoded in authorization metadata', () async {
      final t = transport(token: 'user:pass');
      await t.post('/v2/vectordb/collections/list', {});
      expect(
        service.lastMetadata?['authorization'],
        base64Encode(utf8.encode('user:pass')),
      );
      await t.close();
    });

    test('omits authorization metadata when no token is set', () async {
      final t = transport(token: null);
      await t.post('/v2/vectordb/collections/list', {});
      expect(service.lastMetadata?.containsKey('authorization'), isFalse);
      await t.close();
    });
  });

  group('database routing', () {
    test('sends an empty dbName for the default database', () async {
      final t = transport(database: 'default');
      await t.post('/v2/vectordb/collections/list', {});
      expect(service.lastDbName, isEmpty);
      await t.close();
    });

    test('forwards an explicit non-default database name', () async {
      final t = transport(database: 'db_generated_123');
      await t.post('/v2/vectordb/collections/list', {});
      expect(service.lastDbName, 'db_generated_123');
      await t.close();
    });
  });

  group('collections', () {
    test('listCollections returns the collection names', () async {
      service.collections = ['a', 'b'];
      final c = client();
      expect(await c.collections.listCollections(), ['a', 'b']);
      await c.close();
    });

    test('createCollection marks the primary key field', () async {
      final c = client();
      await c.collections.createCollection(
        CreateCollectionRequest(
          collectionName: 'docs',
          schema: CollectionSchema(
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

      final schemaProto = sch.CollectionSchema.fromBuffer(
        service.lastCreateCollection!.schema,
      );
      final idField = schemaProto.fields.firstWhere((f) => f.name == 'id');
      expect(idField.isPrimaryKey, isTrue);
      expect(idField.dataType, sch_enum.DataType.Int64);
      await c.close();
    });

    test('describeCollection surfaces schema fields at the top level',
        () async {
      service.describeSchema = sch.CollectionSchema(
        enableDynamicField: true,
        fields: [
          sch.FieldSchema(
            name: 'id',
            dataType: sch_enum.DataType.Int64,
            isPrimaryKey: true,
          ),
          sch.FieldSchema(
            name: 'vec',
            dataType: sch_enum.DataType.FloatVector,
            typeParams: [cmn.KeyValuePair(key: 'dim', value: '4')],
          ),
        ],
      );

      final c = client();
      final info = await c.collections.describeCollection('docs');
      expect(info.fields.map((f) => f.fieldName), ['id', 'vec']);
      expect(info.enableDynamicField, isTrue);
      final pk = info.fields.firstWhere((f) => f.fieldName == 'id');
      expect(pk.isPrimaryKey, isTrue);
      await c.close();
    });
  });

  group('indexes', () {
    test('createIndex forwards the index type from the top-level field',
        () async {
      final c = client();
      await c.indexes.createIndex(
        'docs',
        [
          IndexParams(
            fieldName: 'vec',
            indexName: 'vec_idx',
            metricType: MetricType.cosine,
            indexType: IndexType.ivfFlat,
            params: {'nlist': 128},
          ),
        ],
      );

      final extra = {
        for (final kv in service.lastCreateIndex!.extraParams) kv.key: kv.value,
      };
      expect(extra['index_type'], 'IVF_FLAT');
      expect(extra['metric_type'], 'COSINE');
      expect(extra['nlist'], '128');
      await c.close();
    });
  });

  group('partitions', () {
    test('hasPartition returns true', () async {
      service.hasPartitionValue = true;
      final c = client();
      expect(await c.partitions.hasPartition('docs', 'p1'), isTrue);
      await c.close();
    });

    test('hasPartition returns false', () async {
      service.hasPartitionValue = false;
      final c = client();
      expect(await c.partitions.hasPartition('docs', 'p1'), isFalse);
      await c.close();
    });
  });

  group('search', () {
    test('flattens results into the REST hit shape', () async {
      service.searchResults = sch.SearchResultData(
        topks: [Int64(2)],
        topK: Int64(2),
        scores: [0.9, 0.8],
        ids: sch.IDs(intId: sch.LongArray(data: [Int64(10), Int64(20)])),
        fieldsData: [
          sch.FieldData(
            fieldName: 'category',
            type: sch_enum.DataType.VarChar,
            scalars: sch.ScalarField(
              stringData: sch.StringArray(data: ['tech', 'art']),
            ),
          ),
        ],
      );

      final c = client();
      final results = await c.search.search(
        SearchRequest(
          collectionName: 'docs',
          vectors: [
            [0.1, 0.2, 0.3, 0.4],
          ],
          annsField: 'vec',
          limit: 2,
          outputFields: ['category'],
          // Empty params must not throw a Map<dynamic,dynamic> cast error.
          searchParams: {'metricType': 'COSINE', 'params': {}},
        ),
      );

      expect(results, hasLength(1));
      final hits = results.first;
      expect(hits.map((h) => h.id), [10, 20]);
      expect(hits.map((h) => h.distance), [
        closeTo(0.9, 1e-6),
        closeTo(0.8, 1e-6),
      ]);
      expect(hits.map((h) => h.entity['category']), ['tech', 'art']);

      // The empty params map is serialised as an empty JSON object.
      final sp = {
        for (final kv in service.lastSearch!.searchParams) kv.key: kv.value,
      };
      expect(sp['params'], '{}');
      expect(sp['metric_type'], 'COSINE');
      await c.close();
    });
  });

  group('error handling', () {
    test('throws MilvusException when the status code is non-zero', () async {
      service.statusCode = 100;
      final c = client();
      await expectLater(
        c.collections.listCollections(),
        throwsA(isA<MilvusException>().having((e) => e.code, 'code', 100)),
      );
      await c.close();
    });
  });

  group('Milvus 2.5 / 2.6 / 3.0 gRPC RPCs', () {
    test('addField and dropCollectionProperties send expected protos',
        () async {
      final c = client();
      await c.collections.addField(
        'docs',
        const FieldSchema(
          fieldName: 'note',
          dataType: DataType.varChar,
          isNullable: true,
        ),
      );
      expect(service.lastAddField!.collectionName, 'docs');
      final decodedField = sch.FieldSchema.fromBuffer(
        service.lastAddField!.schema,
      );
      expect(decodedField.name, 'note');
      expect(decodedField.nullable, isTrue);

      await c.collections.dropCollectionProperties(
        'docs',
        ['collection.ttl.seconds'],
      );
      expect(service.lastAlterCollection!.deleteKeys, [
        'collection.ttl.seconds',
      ]);
      await c.close();
    });

    test('upsert forwards partialUpdate and fieldOps', () async {
      final c = client();
      await c.entities.upsert(
        const UpsertRequest(
          collectionName: 'docs',
          data: [
            {'id': 1, 'title': 'updated'},
          ],
          partialUpdate: true,
          fieldOps: [
            FieldOp(fieldName: 'title', op: FieldUpdateOp.replace),
          ],
        ),
      );
      expect(service.lastUpsert!.partialUpdate, isTrue);
      expect(service.lastUpsert!.fieldOps.single.fieldName, 'title');
      expect(
        service.lastUpsert!.fieldOps.single.op,
        sch_enum.FieldPartialUpdateOp_OpType.REPLACE,
      );
      await c.close();
    });

    test('search encodes text data, functionScore, and orderByFields',
        () async {
      service.searchResults = sch.SearchResultData(
        topks: [Int64(1)],
        topK: Int64(1),
        scores: [1.5],
        ids: sch.IDs(intId: sch.LongArray(data: [Int64(5)])),
      );
      final c = client();
      final res = await c.search.search(
        SearchRequest(
          collectionName: 'docs',
          data: const ['flutter vector search'],
          annsField: 'sparse_vec',
          limit: 1,
          orderByFields: const ['ts:desc'],
          functionScore: FunctionScore(
            functions: [
              FunctionSchema.boost(
                name: 'b1',
                filter: 'vip == true',
                weight: 1.5,
              ),
            ],
          ),
        ),
      );
      expect(res.first.single.id, 5);
      expect(service.lastSearch!.hasFunctionScore(), isTrue);
      expect(
        service.lastSearch!.functionScore.functions.single.name,
        'b1',
      );
      final sp = {
        for (final kv in service.lastSearch!.searchParams) kv.key: kv.value,
      };
      expect(sp['order_by_fields'], 'ts:desc');
      await c.close();
    });

    test('privilegeGroups and snapshots and refreshExternalCollection work',
        () async {
      final c = client();
      await c.privilegeGroups.createPrivilegeGroup('readers');
      await c.privilegeGroups.addPrivilegesToGroup('readers', ['Query']);
      expect(
        service.lastOperatePrivilegeGroup!.type,
        mv.OperatePrivilegeGroupType.AddPrivilegesToGroup,
      );
      final groups = await c.privilegeGroups.listPrivilegeGroups();
      expect(groups.single.groupName, 'readers');
      await c.privilegeGroups.dropPrivilegeGroup('readers');

      await c.snapshots.createSnapshot(
        const CreateSnapshotRequest(
          collectionName: 'docs',
          snapshotName: 'snap_1',
          compactionProtectionSeconds: 60,
        ),
      );
      expect(service.lastCreateSnapshot!.name, 'snap_1');
      expect(await c.snapshots.listSnapshots(collectionName: 'docs'), [
        'snap_1',
      ]);
      final snap = await c.snapshots.describeSnapshot('docs', 'snap_1');
      expect(snap.createTs, 12345);
      final restoreJob = await c.snapshots.restoreSnapshot(
        const RestoreSnapshotRequest(
          sourceCollectionName: 'docs',
          targetCollectionName: 'docs_copy',
          snapshotName: 'snap_1',
          rewriteData: true,
        ),
      );
      expect(restoreJob, '77');
      expect(service.lastRestoreSnapshot!.rewriteData, isTrue);
      await c.snapshots.dropSnapshot('docs', 'snap_1');

      final refreshJob = await c.collections.refreshExternalCollection(
        'lake_col',
        externalSource: 's3://bucket/lake/',
        externalSpec: '{"format":"parquet"}',
      );
      expect(refreshJob, '88');
      expect(service.lastRefreshExternal!.externalSource, 's3://bucket/lake/');
      await c.close();
    });
  });
}
