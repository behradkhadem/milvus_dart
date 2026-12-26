import 'package:meta/meta.dart';

import 'field_schema.dart';

/// Schema for a nested `StructArray` field in a collection (Requires Milvus >= 3.0).
@immutable
class StructArrayFieldSchema {
  final String name;
  final List<FieldSchema> fields;
  final String description;
  final bool nullable;
  final Map<String, dynamic> typeParams;

  const StructArrayFieldSchema({
    required this.name,
    required this.fields,
    this.description = '',
    this.nullable = false,
    this.typeParams = const {},
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'fields': fields.map((f) => f.toJson()).toList(),
        if (description.isNotEmpty) 'description': description,
        if (nullable) 'nullable': true,
        if (typeParams.isNotEmpty) 'typeParams': typeParams,
      };

  factory StructArrayFieldSchema.fromJson(Map<String, dynamic> json) {
    return StructArrayFieldSchema(
      name: (json['name'] ?? json['fieldName']) as String,
      fields: (json['fields'] as List<dynamic>? ?? [])
          .map((f) => FieldSchema.fromJson(f as Map<String, dynamic>))
          .toList(),
      description: json['description'] as String? ?? '',
      nullable: (json['nullable'] ?? json['isNullable']) as bool? ?? false,
      typeParams: (json['typeParams'] as Map<String, dynamic>?) ?? const {},
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StructArrayFieldSchema &&
          name == other.name &&
          description == other.description &&
          nullable == other.nullable &&
          _listEquals(fields, other.fields);

  @override
  int get hashCode =>
      Object.hash(name, description, nullable, Object.hashAll(fields));

  static bool _listEquals<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
