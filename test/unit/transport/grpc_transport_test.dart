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
      final idField =
          schemaProto.fields.firstWhere((f) => f.name == 'id');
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
}
