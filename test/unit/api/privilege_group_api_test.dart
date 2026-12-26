import 'package:milvus_dart/src/api/privilege_group_api.dart';
import 'package:milvus_dart/src/exceptions/milvus_exception.dart';
import 'package:test/test.dart';

import '../../helpers/fake_transport.dart';

void main() {
  late FakeTransport transport;
  late PrivilegeGroupApi api;

  setUp(() {
    transport = FakeTransport();
    api = PrivilegeGroupApi(transport);
  });

  group('createPrivilegeGroup', () {
    test('posts to correct path with group name', () async {
      transport.setResponse('/v2/vectordb/privilege_groups/create', {});
      await api.createPrivilegeGroup('readers');
      expect(
        transport.calls.single.path,
        '/v2/vectordb/privilege_groups/create',
      );
      expect(transport.calls.single.body, {'privilegeGroupName': 'readers'});
    });

    test('propagates transport and Milvus exceptions', () async {
      transport.setError(
        '/v2/vectordb/privilege_groups/create',
        MilvusException(80, 'unauthorized'),
      );
      expect(
        () => api.createPrivilegeGroup('readers'),
        throwsA(isA<MilvusException>()),
      );
    });
  });

  group('dropPrivilegeGroup', () {
    test('posts to correct path with group name', () async {
      transport.setResponse('/v2/vectordb/privilege_groups/drop', {});
      await api.dropPrivilegeGroup('readers');
      expect(
        transport.calls.single.path,
        '/v2/vectordb/privilege_groups/drop',
      );
      expect(transport.calls.single.body, {'privilegeGroupName': 'readers'});
    });

    test('propagates MilvusException', () async {
      transport.setError(
        '/v2/vectordb/privilege_groups/drop',
        MilvusException(1, 'drop failed'),
      );
      expect(
        () => api.dropPrivilegeGroup('readers'),
        throwsA(isA<MilvusException>()),
      );
    });
  });

  group('listPrivilegeGroups', () {
    test('returns parsed PrivilegeGroupInfo list', () async {
      transport.setResponse('/v2/vectordb/privilege_groups/list', [
        {
          'privilegeGroupName': 'readers',
          'privileges': ['Query', 'Search'],
        },
      ]);
      final groups = await api.listPrivilegeGroups();
      expect(
        transport.calls.single.path,
        '/v2/vectordb/privilege_groups/list',
      );
      expect(groups, hasLength(1));
      expect(groups.first.groupName, 'readers');
      expect(groups.first.privileges, ['Query', 'Search']);
    });

    test('includes dbName when set and handles null/empty response', () async {
      transport.setResponse('/v2/vectordb/privilege_groups/list', null);
      final groups = await api.listPrivilegeGroups(dbName: 'tenant_a');
      expect(groups, isEmpty);
      expect(transport.calls.single.body['dbName'], 'tenant_a');
    });

    test('propagates MilvusException', () async {
      transport.setError(
        '/v2/vectordb/privilege_groups/list',
        MilvusException(1, 'list failed'),
      );
      expect(
        () => api.listPrivilegeGroups(),
        throwsA(isA<MilvusException>()),
      );
    });
  });

  group('addPrivilegesToGroup', () {
    test('posts to correct path with groupName and privileges', () async {
      transport.setResponse(
        '/v2/vectordb/privilege_groups/add_privileges_to_group',
        {},
      );
      await api.addPrivilegesToGroup('readers', ['Query', 'Search']);
      expect(
        transport.calls.single.path,
        '/v2/vectordb/privilege_groups/add_privileges_to_group',
      );
      expect(transport.calls.single.body, {
        'privilegeGroupName': 'readers',
        'privileges': ['Query', 'Search'],
      });
    });

    test('propagates MilvusException', () async {
      transport.setError(
        '/v2/vectordb/privilege_groups/add_privileges_to_group',
        MilvusException(1, 'add failed'),
      );
      expect(
        () => api.addPrivilegesToGroup('readers', ['Query']),
        throwsA(isA<MilvusException>()),
      );
    });
  });

  group('removePrivilegesFromGroup', () {
    test('posts to correct path with groupName and privileges', () async {
      transport.setResponse(
        '/v2/vectordb/privilege_groups/remove_privileges_from_group',
        {},
      );
      await api.removePrivilegesFromGroup('readers', ['Search']);
      expect(
        transport.calls.single.path,
        '/v2/vectordb/privilege_groups/remove_privileges_from_group',
      );
      expect(transport.calls.single.body, {
        'privilegeGroupName': 'readers',
        'privileges': ['Search'],
      });
    });

    test('propagates MilvusException', () async {
      transport.setError(
        '/v2/vectordb/privilege_groups/remove_privileges_from_group',
        MilvusException(1, 'remove failed'),
      );
      expect(
        () => api.removePrivilegesFromGroup('readers', ['Search']),
        throwsA(isA<MilvusException>()),
      );
    });
  });
}
