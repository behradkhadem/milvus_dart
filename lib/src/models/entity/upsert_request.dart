import 'package:meta/meta.dart';

import '../schema/vector_encoding.dart';
import 'field_op.dart';

/// Request to upsert one or more entities.
///
/// Inserts when the primary key is absent; updates when it already exists.
/// Set [partialUpdate] to `true` (Requires Milvus >= 2.6) to update only the
/// supplied fields without overwriting omitted fields.
@immutable
class UpsertRequest {
  final String collectionName;
  final List<Map<String, dynamic>> data;
  final String? partitionName;

  /// Enables partial-update semantics so omitted fields remain untouched
  /// (Requires Milvus >= 2.6).
  final bool partialUpdate;

  /// Per-field merge directives (`REPLACE`, `ARRAY_APPEND`, `ARRAY_REMOVE`).
  /// Requires Milvus >= 2.6.
  final List<FieldOp> fieldOps;

  final String? dbName;

  const UpsertRequest({
    required this.collectionName,
    required this.data,
    this.partitionName,
    this.partialUpdate = false,
    this.fieldOps = const [],
    this.dbName,
  });

  Map<String, dynamic> toJson() => {
        'collectionName': collectionName,
        'data': data.map(_encodeEntity).toList(),
        if (partitionName != null) 'partitionName': partitionName,
        if (partialUpdate) 'partialUpdate': true,
        if (fieldOps.isNotEmpty)
          'fieldOps': fieldOps.map((op) => op.toJson()).toList(),
        if (dbName != null) 'dbName': dbName,
      };

  static Map<String, dynamic> _encodeEntity(Map<String, dynamic> entity) {
    return entity.map(
      (key, value) => MapEntry(key, VectorEncoding.encodeValue(value)),
    );
  }
}
