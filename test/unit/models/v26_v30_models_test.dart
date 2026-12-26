import 'dart:typed_data';

import 'package:milvus_dart/milvus_dart.dart';
import 'package:test/test.dart';

void main() {
  group('Milvus 2.5 / 2.6 / 3.0 Enums', () {
    test('DataType supports all 2.6/3.0 values and tryFromValue', () {
      for (final dt in [
        DataType.geometry,
        DataType.text,
        DataType.timestamptz,
        DataType.mol,
        DataType.uuid,
        DataType.int8Vector,
        DataType.arrayOfVector,
        DataType.struct,
        DataType.arrayOfStruct,
      ]) {
        expect(DataType.fromValue(dt.value), dt);
        expect(DataType.tryFromValue(dt.value), dt);
      }
      expect(DataType.tryFromValue('FutureType'), isNull);
    });

    test('IndexType supports AUTOINDEX, RaBitQ, RTREE, NGRAM, JSON_PATH', () {
      for (final it in [
        IndexType.autoIndex,
        IndexType.ivfRabitq,
        IndexType.ivfRabitqFastScan,
        IndexType.hnswSq,
        IndexType.hnswPq,
        IndexType.hnswPrq,
        IndexType.hnswRabitq,
        IndexType.rtree,
        IndexType.ngram,
        IndexType.jsonPath,
      ]) {
        expect(IndexType.fromValue(it.value), it);
        expect(IndexType.tryFromValue(it.value), it);
      }
      expect(IndexType.tryFromValue('UNKNOWN_INDEX'), isNull);
    });

    test('MetricType supports BM25, MAX_SIM variants, and empty scalar metric',
        () {
      for (final mt in [
        MetricType.bm25,
        MetricType.maxSim,
        MetricType.maxSimCosine,
        MetricType.maxSimIp,
        MetricType.maxSimL2,
        MetricType.none,
      ]) {
        expect(MetricType.fromValue(mt.value), mt);
        expect(MetricType.tryFromValue(mt.value), mt);
      }
      expect(MetricType.tryFromValue('NO_SUCH_METRIC'), isNull);
    });

    test(
        'IndexInfo.fromJson handles scalar index with empty/missing metricType',
        () {
      final info = IndexInfo.fromJson({
        'indexName': 'geo_rtree',
        'fieldName': 'location',
        'indexType': 'RTREE',
        'metricType': '',
      });
      expect(info.indexType, IndexType.rtree);
      expect(info.metricType, MetricType.none);

      final infoMissingMetric = IndexInfo.fromJson({
        'indexName': 'cat_inv',
        'fieldName': 'category',
        'indexType': 'INVERTED',
      });
      expect(infoMissingMetric.metricType, MetricType.none);
    });
  });

  group('VectorEncoding Int8Vector', () {
    test('encodeValue converts Int8List to List<int>', () {
      final vec = Int8List.fromList([-128, 0, 127]);
      expect(VectorEncoding.encodeValue(vec), [-128, 0, 127]);
    });

    test('encodeVector and decodeVector round-trip Int8Vector', () {
      final vec = Int8List.fromList([-10, 20, 30, -40]);
      final encoded = VectorEncoding.encodeVector(DataType.int8Vector, vec);
      expect(encoded, [-10, 20, 30, -40]);
      final decoded = VectorEncoding.decodeVector(DataType.int8Vector, encoded);
      expect(decoded, isA<Int8List>());
      expect(decoded, vec);
    });
  });

  group('FieldSchema 2.5 / 2.6 / 3.0 flags', () {
    test(
        'round-trips autoId, partition/clustering/function flags, externalField',
        () {
      const original = FieldSchema(
        fieldName: 'tenant_id',
        dataType: DataType.varChar,
        autoId: true,
        isNullable: true,
        isPartitionKey: true,
        isClusteringKey: true,
        isFunctionOutput: true,
        externalField: 'ext_tenant_id',
        elementTypeParams: {'max_length': 128, 'enable_analyzer': true},
      );
      final json = original.toJson();
      expect(json['autoId'], isTrue);
      expect(json['isPartitionKey'], isTrue);
      expect(json['isClusteringKey'], isTrue);
      expect(json['isFunctionOutput'], isTrue);
      expect(json['externalField'], 'ext_tenant_id');

      final restored = FieldSchema.fromJson(json);
      expect(restored, equals(original));
    });

    test('fromJson accepts nullable alias used by add_field', () {
      final f = FieldSchema.fromJson({
        'fieldName': 'created_ts',
        'dataType': 'Timestamptz',
        'nullable': true,
      });
      expect(f.isNullable, isTrue);
      expect(f.dataType, DataType.timestamptz);
    });
  });

  group('FunctionSchema & FunctionScore', () {
    test('FunctionSchema.bm25 round-trips through JSON', () {
      final original = FunctionSchema.bm25(
        name: 'text_bm25_emb',
        inputFieldName: 'document',
        outputFieldName: 'sparse_vector',
      );
      final json = original.toJson();
      expect(json['type'], 'BM25');
      expect(json['inputFieldNames'], ['document']);
      expect(json['outputFieldNames'], ['sparse_vector']);
      expect(FunctionSchema.fromJson(json), equals(original));
    });

    test('FunctionSchema.textEmbedding round-trips through JSON', () {
      final original = FunctionSchema.textEmbedding(
        name: 'openai_emb',
        inputFieldName: 'text',
        outputFieldName: 'dense',
        provider: 'openai',
        modelName: 'text-embedding-3-small',
        extraParams: {'dim': 512},
      );
      final json = original.toJson();
      expect(json['type'], 'TextEmbedding');
      expect((json['params'] as Map)['provider'], 'openai');
      expect((json['params'] as Map)['model_name'], 'text-embedding-3-small');
      expect(FunctionSchema.fromJson(json), equals(original));
    });

    test('FunctionSchema.decay and boost round-trip inside FunctionScore', () {
      final score = FunctionScore(
        functions: [
          FunctionSchema.decay(
            name: 'freshness',
            fieldName: 'timestamp',
            function: DecayFunction.gauss,
            origin: 1735689600,
            scale: 604800,
            offset: 86400,
            decay: 0.5,
          ),
          FunctionSchema.boost(
            name: 'official_boost',
            filter: 'is_official == true',
            weight: 1.5,
          ),
        ],
        params: const {'boost_mode': 'Multiply', 'function_mode': 'Sum'},
      );
      final json = score.toJson();
      final restored = FunctionScore.fromJson(json);
      expect(restored, equals(score));
    });

    test('FunctionType.fromValue throws on unknown, tryFromValue returns null',
        () {
      expect(() => FunctionType.fromValue('Bogus'), throwsArgumentError);
      expect(FunctionType.tryFromValue('Bogus'), isNull);
    });
  });

  group('StructArrayFieldSchema & CollectionSchema', () {
    test('StructArrayFieldSchema round-trips through JSON', () {
      const original = StructArrayFieldSchema(
        name: 'chunks',
        description: 'Document chunks',
        nullable: true,
        fields: [
          FieldSchema(fieldName: 'text', dataType: DataType.varChar),
          FieldSchema(
            fieldName: 'vec',
            dataType: DataType.floatVector,
            elementTypeParams: {'dim': 128},
          ),
        ],
      );
      final json = original.toJson();
      final restored = StructArrayFieldSchema.fromJson(json);
      expect(restored, equals(original));
    });

    test('CollectionSchema round-trips functions, structFields, externalSource',
        () {
      final original = CollectionSchema(
        fields: const [
          FieldSchema(
            fieldName: 'id',
            dataType: DataType.int64,
            isPrimaryKey: true,
          ),
          FieldSchema(
            fieldName: 'doc',
            dataType: DataType.varChar,
            elementTypeParams: {'max_length': 1024, 'enable_analyzer': true},
          ),
          FieldSchema(
            fieldName: 'sparse',
            dataType: DataType.sparseFloatVector,
            isFunctionOutput: true,
          ),
        ],
        functions: [
          FunctionSchema.bm25(
            name: 'bm25_fn',
            inputFieldName: 'doc',
            outputFieldName: 'sparse',
          ),
        ],
        structFields: const [
          StructArrayFieldSchema(
            name: 'items',
            fields: [FieldSchema(fieldName: 'k', dataType: DataType.varChar)],
          ),
        ],
        externalSource: 's3://bucket/lake/',
        externalSpec: '{"format": "parquet"}',
      );

      final json = original.toJson();
      final restored = CollectionSchema.fromJson(json);
      expect(restored.functions, equals(original.functions));
      expect(restored.structFields, equals(original.structFields));
      expect(restored.externalSource, 's3://bucket/lake/');
      expect(restored.externalSpec, '{"format": "parquet"}');
    });
  });

  group('FieldOp', () {
    test('round-trips through JSON', () {
      const op = FieldOp(fieldName: 'tags', op: FieldUpdateOp.arrayAppend);
      final restored = FieldOp.fromJson(op.toJson());
      expect(restored, equals(op));
    });

    test('FieldUpdateOp.fromValue throws on unknown value', () {
      expect(() => FieldUpdateOp.fromValue('UNKNOWN'), throwsArgumentError);
    });
  });

  group('PrivilegeGroupInfo', () {
    test('round-trips through JSON and parses object-shaped privilege list',
        () {
      const original = PrivilegeGroupInfo(
        groupName: 'readers',
        privileges: ['Query', 'Search'],
      );
      expect(PrivilegeGroupInfo.fromJson(original.toJson()), equals(original));

      final fromObjectList = PrivilegeGroupInfo.fromJson({
        'groupName': 'readers',
        'privileges': [
          {'privilegeName': 'Query'},
          {'name': 'Search'},
        ],
      });
      expect(fromObjectList, equals(original));

      final fromCommaString = PrivilegeGroupInfo.fromJson({
        'privilegeGroupName': 'readers',
        'privileges': 'Query, Search',
      });
      expect(fromCommaString, equals(original));
    });
  });

  group('Snapshot models', () {
    test('SnapshotInfo round-trips through JSON', () {
      const original = SnapshotInfo(
        name: 'snap_1',
        collectionName: 'articles',
        description: 'nightly backup',
        partitionNames: ['_default', 'p1'],
        createTs: 1735689600000,
        s3Location: 's3://backups/snap_1',
      );
      expect(SnapshotInfo.fromJson(original.toJson()), equals(original));
    });

    test(
        'CreateSnapshotRequest omits default fields and includes optional ones',
        () {
      const minimal = CreateSnapshotRequest(
        collectionName: 'articles',
        snapshotName: 'snap_1',
      );
      expect(minimal.toJson(), {
        'collectionName': 'articles',
        'snapshotName': 'snap_1',
      });

      const full = CreateSnapshotRequest(
        collectionName: 'articles',
        snapshotName: 'snap_1',
        description: 'daily',
        compactionProtectionSeconds: 3600,
        dbName: 'prod',
      );
      expect(full.toJson(), {
        'collectionName': 'articles',
        'snapshotName': 'snap_1',
        'description': 'daily',
        'compactionProtectionSeconds': 3600,
        'dbName': 'prod',
      });
    });

    test('RestoreSnapshotRequest serializes required and optional fields', () {
      const req = RestoreSnapshotRequest(
        sourceCollectionName: 'articles',
        targetCollectionName: 'articles_restored',
        snapshotName: 'snap_1',
        sourceDbName: 'prod',
        targetDbName: 'staging',
        rewriteData: true,
      );
      expect(req.toJson(), {
        'sourceCollectionName': 'articles',
        'targetCollectionName': 'articles_restored',
        'snapshotName': 'snap_1',
        'sourceDbName': 'prod',
        'targetDbName': 'staging',
        'rewriteData': true,
      });
    });
  });
}
