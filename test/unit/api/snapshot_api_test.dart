import 'package:milvus_dart/src/api/snapshot_api.dart';
import 'package:milvus_dart/src/exceptions/milvus_exception.dart';
import 'package:milvus_dart/src/models/snapshot/create_snapshot_request.dart';
import 'package:milvus_dart/src/models/snapshot/restore_snapshot_request.dart';
import 'package:test/test.dart';

import '../../helpers/fake_transport.dart';

void main() {
  late FakeTransport transport;
  late SnapshotApi api;

  setUp(() {
    transport = FakeTransport();
    api = SnapshotApi(transport);
  });

  group('createSnapshot', () {
    test('posts to correct path with serialized body', () async {
      transport.setResponse('/v2/vectordb/snapshots/create', {});
      await api.createSnapshot(
        const CreateSnapshotRequest(
          collectionName: 'articles',
          snapshotName: 'backup_1',
          description: 'daily',
          compactionProtectionSeconds: 86400,
          dbName: 'prod',
        ),
      );
      expect(transport.calls.single.path, '/v2/vectordb/snapshots/create');
      expect(transport.calls.single.body, {
        'collectionName': 'articles',
        'snapshotName': 'backup_1',
        'description': 'daily',
        'compactionProtectionSeconds': 86400,
        'dbName': 'prod',
      });
    });

    test('propagates MilvusException', () async {
      transport.setError(
        '/v2/vectordb/snapshots/create',
        MilvusException(1000, 'collection not found'),
      );
      expect(
        () => api.createSnapshot(
          const CreateSnapshotRequest(
            collectionName: 'missing',
            snapshotName: 'backup_1',
          ),
        ),
        throwsA(isA<MilvusException>()),
      );
    });
  });

  group('dropSnapshot', () {
    test('posts to correct path with optional dbName', () async {
      transport.setResponse('/v2/vectordb/snapshots/drop', {});
      await api.dropSnapshot('articles', 'backup_1', dbName: 'prod');
      expect(transport.calls.single.path, '/v2/vectordb/snapshots/drop');
      expect(transport.calls.single.body, {
        'collectionName': 'articles',
        'snapshotName': 'backup_1',
        'dbName': 'prod',
      });
    });

    test('propagates MilvusException', () async {
      transport.setError(
        '/v2/vectordb/snapshots/drop',
        MilvusException(1, 'drop failed'),
      );
      expect(
        () => api.dropSnapshot('articles', 'backup_1'),
        throwsA(isA<MilvusException>()),
      );
    });
  });

  group('listSnapshots', () {
    test('returns snapshot names from list response', () async {
      transport.setResponse('/v2/vectordb/snapshots/list', ['s1', 's2']);
      final names = await api.listSnapshots(
        collectionName: 'articles',
        dbName: 'prod',
      );
      expect(transport.calls.single.path, '/v2/vectordb/snapshots/list');
      expect(transport.calls.single.body, {
        'collectionName': 'articles',
        'dbName': 'prod',
      });
      expect(names, ['s1', 's2']);
    });

    test('handles wrapped map and null responses', () async {
      transport.setResponse('/v2/vectordb/snapshots/list', {
        'snapshots': ['s3'],
      });
      expect(await api.listSnapshots(), ['s3']);

      transport.setResponse('/v2/vectordb/snapshots/list', null);
      expect(await api.listSnapshots(), isEmpty);
    });

    test('propagates MilvusException', () async {
      transport.setError(
        '/v2/vectordb/snapshots/list',
        MilvusException(1, 'list failed'),
      );
      expect(() => api.listSnapshots(), throwsA(isA<MilvusException>()));
    });
  });

  group('describeSnapshot', () {
    test('returns parsed SnapshotInfo', () async {
      transport.setResponse('/v2/vectordb/snapshots/describe', {
        'name': 'backup_1',
        'description': 'daily',
        'collectionName': 'articles',
        'partitionNames': ['_default'],
        'createTs': 1735689600,
        's3Location': 's3://bucket/backup_1',
      });
      final info = await api.describeSnapshot(
        'articles',
        'backup_1',
        dbName: 'prod',
      );
      expect(transport.calls.single.path, '/v2/vectordb/snapshots/describe');
      expect(info.name, 'backup_1');
      expect(info.collectionName, 'articles');
      expect(info.partitionNames, ['_default']);
      expect(info.createTs, 1735689600);
      expect(info.s3Location, 's3://bucket/backup_1');
    });

    test('propagates MilvusException', () async {
      transport.setError(
        '/v2/vectordb/snapshots/describe',
        MilvusException(1, 'not found'),
      );
      expect(
        () => api.describeSnapshot('articles', 'missing'),
        throwsA(isA<MilvusException>()),
      );
    });
  });

  group('restoreSnapshot', () {
    test('posts to correct path and returns jobId', () async {
      transport.setResponse('/v2/vectordb/snapshots/restore', {'jobId': '99'});
      final jobId = await api.restoreSnapshot(
        const RestoreSnapshotRequest(
          sourceCollectionName: 'articles',
          targetCollectionName: 'articles_copy',
          snapshotName: 'backup_1',
          rewriteData: true,
        ),
      );
      expect(transport.calls.single.path, '/v2/vectordb/snapshots/restore');
      expect(jobId, '99');
      expect(transport.calls.single.body['rewriteData'], isTrue);
    });

    test('propagates MilvusException', () async {
      transport.setError(
        '/v2/vectordb/snapshots/restore',
        MilvusException(1, 'restore failed'),
      );
      expect(
        () => api.restoreSnapshot(
          const RestoreSnapshotRequest(
            sourceCollectionName: 'articles',
            targetCollectionName: 'articles_copy',
            snapshotName: 'backup_1',
          ),
        ),
        throwsA(isA<MilvusException>()),
      );
    });
  });
}
