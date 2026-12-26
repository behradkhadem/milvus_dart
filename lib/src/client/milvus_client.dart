import '../api/alias_api.dart';
import '../api/bulk_import_api.dart';
import '../api/collection_api.dart';
import '../api/database_api.dart';
import '../api/entity_api.dart';
import '../api/index_api.dart';
import '../api/partition_api.dart';
import '../api/privilege_group_api.dart';
import '../api/resource_group_api.dart';
import '../api/role_api.dart';
import '../api/search_api.dart';
import '../api/snapshot_api.dart';
import '../api/user_api.dart';
import '../transport/grpc_transport_stub.dart'
    if (dart.library.io) '../transport/grpc_transport.dart';
import '../transport/http_transport.dart';
import '../transport/transport.dart';
import 'client_config.dart';

/// Public facade for the Milvus REST API v2.
///
/// Construct with a [MilvusConfig] for production use:
/// ```dart
/// final client = MilvusClient(MilvusConfig(host: 'localhost'));
/// await client.collections.listCollections();
/// await client.close();
/// ```
///
/// For testing, inject a custom [Transport]:
/// ```dart
/// final client = MilvusClient.withTransport(FakeTransport());
/// ```
class MilvusClient {
  final Transport _transport;

  /// Collection management operations.
  late final CollectionApi collections;

  /// Index management operations.
  late final IndexApi indexes;

  /// Partition management operations.
  late final PartitionApi partitions;

  /// Entity insert / upsert / delete / get operations.
  late final EntityApi entities;

  /// ANN search, hybrid search, and scalar query operations.
  late final SearchApi search;

  /// Database (multi-tenancy) management operations.
  late final DatabaseApi databases;

  /// Collection alias management operations.
  late final AliasApi aliases;

  /// Bulk import job operations.
  late final BulkImportApi bulkImport;

  /// User management operations.
  late final UserApi users;

  /// Role and privilege management operations.
  late final RoleApi roles;

  /// RBAC privilege group management operations (Milvus >= 2.5).
  late final PrivilegeGroupApi privilegeGroups;

  /// Resource group management operations.
  late final ResourceGroupApi resourceGroups;

  /// Point-in-time collection snapshot operations (Milvus >= 3.0).
  late final SnapshotApi snapshots;

  /// Creates a client that connects to Milvus via REST (HTTP/2) using [config].
  MilvusClient(MilvusConfig config) : _transport = HttpTransport(config) {
    _init();
  }

  /// Creates a client that connects to Milvus via gRPC using [config].
  ///
  /// Not supported on Flutter Web — use the default [MilvusClient] constructor
  /// (REST) on that platform.
  MilvusClient.grpc(MilvusConfig config) : _transport = GrpcTransport(config) {
    _init();
  }

  /// Creates a client with an injected [transport] — for testing.
  MilvusClient.withTransport(Transport transport) : _transport = transport {
    _init();
  }

  void _init() {
    collections = CollectionApi(_transport);
    indexes = IndexApi(_transport);
    partitions = PartitionApi(_transport);
    entities = EntityApi(_transport);
    search = SearchApi(_transport);
    databases = DatabaseApi(_transport);
    aliases = AliasApi(_transport);
    bulkImport = BulkImportApi(_transport);
    users = UserApi(_transport);
    roles = RoleApi(_transport);
    privilegeGroups = PrivilegeGroupApi(_transport);
    resourceGroups = ResourceGroupApi(_transport);
    snapshots = SnapshotApi(_transport);
  }

  /// Releases underlying transport resources.
  Future<void> close() => _transport.close();
}
