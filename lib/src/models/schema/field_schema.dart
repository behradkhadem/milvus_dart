import 'package:meta/meta.dart';

import 'data_type.dart';

/// Schema definition for a single collection field.
@immutable
class FieldSchema {
  final String fieldName;
  final DataType dataType;
  final bool isPrimaryKey;

  /// Auto-generate primary key IDs on this field.
  final bool autoId;

  /// Nullable fields are supported from Milvus 2.4+.
  final bool isNullable;

  /// Server-side default value for nullable fields (Milvus 2.4+).
  final dynamic defaultValue;

  /// Marks this field as the partition key for logical partitioning.
  final bool isPartitionKey;

  /// Marks this field as the clustering key.
  final bool isClusteringKey;

  /// Marks this field as populated by a server-side [FunctionSchema] (Milvus 2.5+).
  final bool isFunctionOutput;

  /// External lake column name for External Collections (Requires Milvus >= 3.0).
  final String? externalField;

  /// Type-specific parameters: `dim` for vectors, `max_length` / `enable_analyzer`
  /// for VarChar, `max_capacity` + `element_type` for Array fields.
  final Map<String, dynamic> elementTypeParams;

  const FieldSchema({
    required this.fieldName,
    required this.dataType,
    this.isPrimaryKey = false,
    this.autoId = false,
    this.isNullable = false,
    this.defaultValue,
    this.isPartitionKey = false,
    this.isClusteringKey = false,
    this.isFunctionOutput = false,
    this.externalField,
    this.elementTypeParams = const {},
  });

  Map<String, dynamic> toJson() => {
        'fieldName': fieldName,
        'dataType': dataType.value,
        if (isPrimaryKey) 'isPrimary': true,
        if (autoId) 'autoId': true,
        if (isNullable) 'isNullable': true,
        if (defaultValue != null) 'defaultValue': defaultValue,
        if (isPartitionKey) 'isPartitionKey': true,
        if (isClusteringKey) 'isClusteringKey': true,
        if (isFunctionOutput) 'isFunctionOutput': true,
        if (externalField != null) 'externalField': externalField,
        if (elementTypeParams.isNotEmpty)
          'elementTypeParams': elementTypeParams,
      };

  /// Parses a field returned by the server.
  ///
  /// Handles two wire formats:
  /// - create-schema format: `fieldName`, `dataType`, `isPrimary`, `elementTypeParams` as object
  /// - describeCollection format: `name`, `type`, `primaryKey`, `params` as list
  factory FieldSchema.fromJson(Map<String, dynamic> json) {
    final fieldName = (json['fieldName'] ?? json['name']) as String;
    final dataType = DataType.fromValue(
      (json['dataType'] ?? json['type']) as String,
    );
    final isPrimaryKey = (json['isPrimaryKey'] ??
            json['isPrimary'] ??
            json['primaryKey']) as bool? ??
        false;
    final autoId = (json['autoId'] ?? json['autoID']) as bool? ?? false;
    final isNullable =
        (json['isNullable'] ?? json['nullable']) as bool? ?? false;
    final rawParams = json['elementTypeParams'] ?? json['params'];
    return FieldSchema(
      fieldName: fieldName,
      dataType: dataType,
      isPrimaryKey: isPrimaryKey,
      autoId: autoId,
      isNullable: isNullable,
      defaultValue: json['defaultValue'],
      isPartitionKey: json['isPartitionKey'] as bool? ?? false,
      isClusteringKey: json['isClusteringKey'] as bool? ?? false,
      isFunctionOutput: json['isFunctionOutput'] as bool? ?? false,
      externalField: json['externalField'] as String?,
      elementTypeParams: _parseElementTypeParams(rawParams),
    );
  }

  static Map<String, dynamic> _parseElementTypeParams(dynamic raw) {
    if (raw == null) return const {};
    if (raw is Map<String, dynamic>) return raw;
    if (raw is List) {
      return {
        for (final item in raw)
          (item as Map<String, dynamic>)['key'] as String:
              _coerceParamValue(item['value']),
      };
    }
    return const {};
  }

  // Milvus returns numeric params as strings in the list format; coerce back.
  static dynamic _coerceParamValue(dynamic v) {
    if (v is! String) return v;
    final asInt = int.tryParse(v);
    if (asInt != null) return asInt;
    final asDouble = double.tryParse(v);
    if (asDouble != null) return asDouble;
    return v;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FieldSchema &&
          fieldName == other.fieldName &&
          dataType == other.dataType &&
          isPrimaryKey == other.isPrimaryKey &&
          autoId == other.autoId &&
          isNullable == other.isNullable &&
          defaultValue == other.defaultValue &&
          isPartitionKey == other.isPartitionKey &&
          isClusteringKey == other.isClusteringKey &&
          isFunctionOutput == other.isFunctionOutput &&
          externalField == other.externalField;

  @override
  int get hashCode => Object.hash(
        fieldName,
        dataType,
        isPrimaryKey,
        autoId,
        isNullable,
        defaultValue,
        isPartitionKey,
        isClusteringKey,
        isFunctionOutput,
        externalField,
      );
}
