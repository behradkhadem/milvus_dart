import 'package:meta/meta.dart';

import '../schema/field_schema.dart';
import '../schema/function_schema.dart';
import '../schema/struct_array_field_schema.dart';

/// Schema describing the fields, functions, and optional external source of a
/// Milvus collection.
@immutable
class CollectionSchema {
  final bool autoID;
  final bool enableDynamicField;
  final List<FieldSchema> fields;
  final String description;

  /// Server-side functions (e.g. BM25, TextEmbedding). Requires Milvus >= 2.5.
  final List<FunctionSchema> functions;

  /// Nested `StructArray` fields. Requires Milvus >= 3.0.
  final List<StructArrayFieldSchema> structFields;

  /// External data lake source URI (e.g. `s3://bucket/path/`). Requires Milvus >= 3.0.
  final String? externalSource;

  /// JSON-encoded external table spec (e.g. `{"format": "parquet"}`). Requires Milvus >= 3.0.
  final String? externalSpec;

  const CollectionSchema({
    required this.fields,
    this.autoID = false,
    this.enableDynamicField = false,
    this.description = '',
    this.functions = const [],
    this.structFields = const [],
    this.externalSource,
    this.externalSpec,
  });

  Map<String, dynamic> toJson() => {
        'autoID': autoID || fields.any((f) => f.autoId),
        'enableDynamicField': enableDynamicField,
        'fields': fields.map((f) => f.toJson()).toList(),
        if (description.isNotEmpty) 'description': description,
        if (functions.isNotEmpty)
          'functions': functions.map((f) => f.toJson()).toList(),
        if (structFields.isNotEmpty)
          'structFields': structFields.map((s) => s.toJson()).toList(),
        if (externalSource != null) 'externalSource': externalSource,
        if (externalSpec != null) 'externalSpec': externalSpec,
      };

  factory CollectionSchema.fromJson(Map<String, dynamic> json) {
    return CollectionSchema(
      autoID: json['autoID'] as bool? ?? false,
      enableDynamicField: json['enableDynamicField'] as bool? ?? false,
      fields: (json['fields'] as List<dynamic>? ?? [])
          .map((f) => FieldSchema.fromJson(f as Map<String, dynamic>))
          .toList(),
      description: json['description'] as String? ?? '',
      functions: (json['functions'] as List<dynamic>? ?? [])
          .map((f) => FunctionSchema.fromJson(f as Map<String, dynamic>))
          .toList(),
      structFields: (json['structFields'] as List<dynamic>? ?? [])
          .map(
              (s) => StructArrayFieldSchema.fromJson(s as Map<String, dynamic>))
          .toList(),
      externalSource: json['externalSource'] as String?,
      externalSpec: json['externalSpec'] as String?,
    );
  }
}
