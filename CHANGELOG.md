# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [0.4.0] - 2026-12-26

### Added

- **Milvus 2.5 / 2.6 / 3.0 schema & enum parity**
  - Expanded `DataType` (`Geometry`, `Text`, `Timestamptz`, `Mol`, `UUID`, `Int8Vector`, `ArrayOfVector`, `Struct`, `ArrayOfStruct`), `IndexType` (`AUTOINDEX`, `IVF_RABITQ`, `IVF_RABITQ_FASTSCAN`, `HNSW_SQ`, `HNSW_PQ`, `HNSW_PRQ`, `HNSW_RABITQ`, `RTREE`, `NGRAM`, `JSON_PATH`), and `MetricType` (`BM25`, `MAX_SIM*`, and `MetricType.none` for scalar indexes), plus `tryFromValue(...)` helpers on all three enums.
  - `Int8Vector` (`Int8List`) support in `VectorEncoding`.
  - `FunctionSchema` & `FunctionType` (`BM25`, `TextEmbedding`, `Rerank`, `MinHash`, `MolFingerprint`) with convenience constructors `.bm25()`, `.textEmbedding()`, `.decay()`, and `.boost()`.
  - `StructArrayFieldSchema` and external-collection schema fields (`externalSource`, `externalSpec`, `FieldSchema.externalField`, `autoId`, `isPartitionKey`, `isClusteringKey`, `isFunctionOutput`).
- **Search, reranking & partial upsert upgrades**
  - `SearchRequest.data` optional field for non-float queries (BM25 raw text, sparse vectors, binary/fp16/int8 vectors) while keeping `SearchRequest.vectors` strictly typed as `List<List<double>>`.
  - `FunctionScore` (decay & boost rerankers) on `SearchRequest` and `HybridSearchRequest`.
  - Server-side `orderByFields` on `QueryRequest`, `SearchRequest`, and `HybridSearchRequest` (Milvus 3.0).
  - `UpsertRequest.partialUpdate` and `FieldOp` (`REPLACE`, `ARRAY_APPEND`, `ARRAY_REMOVE`) (Milvus 2.6+).
- **New Collection, RBAC Privilege Group & Snapshot APIs (REST + gRPC)**
  - `CollectionApi.addField`, `CollectionApi.dropCollectionProperties`, and `CollectionApi.refreshExternalCollection`.
  - `PrivilegeGroupApi` (`client.privilegeGroups.*`) — `createPrivilegeGroup`, `dropPrivilegeGroup`, `listPrivilegeGroups`, `addPrivilegesToGroup`, `removePrivilegesFromGroup`.
  - `SnapshotApi` (`client.snapshots.*`) — `createSnapshot`, `dropSnapshot`, `listSnapshots`, `describeSnapshot`, `restoreSnapshot`.
  - `MilvusConfig.floatVectorEncoding` (`Accept-Type-Float-Vector-Encoding` header for REST).
- **Tests** — 61 new unit tests (model round-trips, API tests, HTTP & in-process gRPC transport tests) plus a live-server integration test suite (`test/integration/milvus_integration_test.dart`, skipped unless `MILVUS_HOST` is set); total suite: **300 tests**.

### Fixed

- `IndexInfo.fromJson` now defaults empty/missing `metricType` to `MetricType.none` so `describeIndex` no longer throws on scalar indexes (`INVERTED`, `BITMAP`, `RTREE`, etc.).
- `SearchIterator.pages` now parses the flat REST v2 / gRPC hit list format in addition to nested per-query lists.
- `GrpcTransport._search` and `_hybridSearch` now omit `metric_type` when unspecified so Milvus infers the index's metric (`COSINE`, `BM25`, etc.) instead of forcing `IP`.
- `PrivilegeGroupInfo.fromJson` now parses Milvus REST v2's comma-separated `privileges` string format.
- `CollectionApi.addField` emits `nullable: true` for REST v2 `collections/fields/add`, and `CollectionSchema.toJson` propagates field-level `autoId` to schema-level `autoID`.

---

## [0.3.2] - 2026-07-18

### Fixed

Seven `GrpcTransport` bugs found by testing every RPC end-to-end against a live Zilliz Cloud serverless endpoint. The REST transport was unaffected; these all lived in the gRPC request/response mapping.

- **gRPC authentication** — the token is now base64-encoded in the `authorization` metadata, as Milvus gRPC expects (the REST path uses a raw `Bearer` header). Previously every gRPC call failed with `UNAUTHENTICATED`.
- **Database routing** — send an empty `dbName` instead of the literal `'default'`. Zilliz Cloud serverless uses a generated database name, so forcing `'default'` made `listCollections` return empty and `createCollection` hit a bogus collection-limit error. An empty `dbName` lets the server pick its default database and mirrors how the REST path omits `dbName`.
- **`createCollection`** — read the primary-key flag from `isPrimary` (the key `FieldSchema.toJson` emits) instead of `isPrimaryKey`, which was silently dropped and caused "primary key is not specified".
- **`describeCollection`** — schema fields are now exposed at the top level of the response so `CollectionInfo.fromJson` parses gRPC and HTTP identically; fields previously always came back empty. Aligned `createdTime`/`autoID` keys.
- **`createIndex`** — handle the `indexParams` list form sent by `IndexApi.createIndex`, not just the flat spec used internally by `createCollection`; a standalone `createIndex` previously sent an empty field name. Index type is also read from the top-level field.
- **`hasPartition`** — returns `{'has': bool}` to match the REST contract instead of a raw `bool`, which threw a cast error in `PartitionApi`.
- **`search`** — flatten per-query results into the single flat hit list the REST contract (and `SearchApi`) expects. Nested param maps are also coerced so empty `{}` search/index params no longer throw a `Map<dynamic, dynamic>` cast error.

### Added

- 12 unit tests for `GrpcTransport` driving a real transport against an in-process fake Milvus gRPC server (no network), covering each fix above; total suite: **239 tests**.

---

## [0.3.1] - 2026-06-08

### Fixed

- **`FieldSchema` JSON alignment** — renamed serialized key from `isPrimaryKey` to `isPrimary`; `fromJson` now handles both `createCollection` and `describeCollection` wire formats with fallback for field, data-type, and param key variants.
- **`SearchApi` response parsing** — REST API v2 returns a flat hit list, not nested groups; the parsed list is now wrapped in an outer list to preserve the existing return type.
- **`DeleteRequest` wire format** — aligns with REST v2's filter-only delete: added `primaryKeyField` parameter, IDs are converted to a filter expression instead of being sent as a raw list, and `filter` is always included in the serialized JSON.
- **gRPC `Authorization` header** — removed duplicate `Bearer` prefix; fixed null-safety handling in `GrpcTransport`.
- **Example fixes** — corrected reversed `createAlias` argument order; updated search hit access to `hit.id`; added `releaseCollection` before partition drop; wrapped collection drop in `try/catch` for serverless timeout resilience.
- **Unit test alignment** — updated `schema_test`, `entity_api_test`, and `search_api_test` to match the corrected wire-format behavior above.

---

## [0.3.0] - 2026-05-18

### Added

- **gRPC transport** (`MilvusClient.grpc(config)`) — maps all ~50 REST paths to Milvus gRPC RPCs via a switch-expression dispatch table in `GrpcTransport`; REST and gRPC expose an identical public API.
- **Flutter Web stub** (`grpc_transport_stub.dart`) selected via conditional import; throws `UnsupportedError` on platforms where `dart:io` is unavailable instead of failing at compile time.
- **`SearchIterator`** — stream-based cursor that pages through search results, advancing offset by `pageSize` each round-trip and stopping at the Milvus 16,384 offset ceiling.
- **`QueryIterator`** — same cursor pattern for `query` results; both iterators are exported from the top-level barrel.
- Columnar ↔ row conversion inside `GrpcTransport` so callers always work with the same row-oriented models regardless of transport.
- Sparse vector encoding and placeholder group-binary encoding for vector search over gRPC.
- 14 new unit tests covering iterator paging, early-stop at the offset ceiling, error propagation, and the web stub's `UnsupportedError`; total suite: **227 tests**.
- `example/grpc_and_iterators.dart` demonstrating gRPC connection, search/query over gRPC, `QueryIterator` full scan, and `SearchIterator` paging.

### Changed

- Bumped `grpc` dependency `^4.0.1` → `^5.0.0` and `protobuf` `^3.1.0` → `^6.0.0` to match the generated proto stubs API.
- README updated with a transport comparison table, gRPC quick-start, iterator usage examples, and a platform support matrix (REST vs gRPC).

---

## [0.2.0] - 2026-05-17

### Added

- **`DatabaseApi`** (`client.databases.*`) — `createDatabase`, `dropDatabase`, `listDatabases`, `describeDatabase`, `alterDatabaseProperties`.
- **`AliasApi`** (`client.aliases.*`) — `createAlias`, `dropAlias`, `alterAlias`, `listAliases`, `describeAlias`.
- **`BulkImportApi`** (`client.bulkImport.*`) — `bulkImport`, `getBulkImportState`, `listBulkImportJobs`; supports Parquet, JSON, and NumPy sources.
- **`UserApi`** (`client.users.*`) — `createUser`, `dropUser`, `updatePassword`, `listUsers`, `describeUser`, `grantRole`, `revokeRole`.
- **`RoleApi`** (`client.roles.*`) — `createRole`, `dropRole`, `listRoles`, `describeRole`, `grantPrivilege`, `revokePrivilege`.
- **`ResourceGroupApi`** (`client.resourceGroups.*`) — `createResourceGroup`, `dropResourceGroup`, `describeResourceGroup`, `listResourceGroups`, `transferNode`, `transferReplica`.
- **Collection extras** on `CollectionApi` — `renameCollection`, `compactCollection`, `alterCollectionProperties`.
- **Hybrid search** — `SearchApi.hybridSearch(HybridSearchRequest)` with a `sealed` `Reranker` class: `WeightedRanker` and `RRFRanker`.
- All six new API namespaces wired into `MilvusClient` and exported from the top-level barrel.
- 127 new unit tests following the five-scenario FakeTransport pattern; total suite: **213 tests**.

---

## [0.1.0] - 2026-05-17

### Added

- **`Transport` interface** — abstract contract decoupling API logic from the wire protocol.
- **`HttpTransport`** — REST implementation backed by `package:http`; accepts an optional `http.Client` constructor parameter as a test seam so unit tests never touch the network.
- **`MilvusConfig`** — host, port, token, TLS, and timeout configuration; `MilvusClient.withTransport()` factory for injecting custom transports in tests.
- **`MilvusException` hierarchy** — base class plus seven typed subclasses: `AuthException`, `CollectionException`, `IndexException`, `EntityException`, `SearchException`, `RateLimitException`, `ServerException`.
- **Schema models** — `DataType`, `IndexType`, `MetricType`, `ConsistencyLevel`, `FieldSchema` (handles both `elementTypeParams` wire formats), `VectorEncoding` (Float32, BFloat16, Float16, Binary, Sparse).
- **`CollectionApi`** (`client.collections.*`) — `createCollection`, `dropCollection`, `listCollections`, `describeCollection`, `hasCollection`, `loadCollection`, `releaseCollection`, `getCollectionStats`, `getLoadState`.
- **`IndexApi`** (`client.indexes.*`) — `createIndex`, `dropIndex`, `listIndexes`, `describeIndex`.
- **`PartitionApi`** (`client.partitions.*`) — `createPartition`, `dropPartition`, `listPartitions`, `hasPartition`, `loadPartitions`, `releasePartitions`, `getPartitionStats`.
- **`EntityApi`** (`client.entities.*`) — `insert`, `upsert`, `delete`, `get`.
- **`SearchApi`** (`client.search.*`) — `search`, `query`.
- **`FakeTransport`** and **`Fixtures`** test helpers; all unit tests operate with zero real network calls.
- Round-trip (`fromJson` → `toJson` → `fromJson`) serialization tests for every model class.
- 86 unit tests; `dart analyze` zero issues.
