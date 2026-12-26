import 'package:meta/meta.dart';

/// Per-field update operations supported by partial upsert (Requires Milvus >= 2.6).
enum FieldUpdateOp {
  replace('REPLACE'),
  arrayAppend('ARRAY_APPEND'),
  arrayRemove('ARRAY_REMOVE');

  const FieldUpdateOp(this.value);

  final String value;

  static FieldUpdateOp fromValue(String value) {
    return FieldUpdateOp.values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw ArgumentError('Unknown FieldUpdateOp: $value'),
    );
  }
}

/// Directive specifying how a single field should be merged during a partial
/// upsert (Requires Milvus >= 2.6).
@immutable
class FieldOp {
  final String fieldName;
  final FieldUpdateOp op;

  const FieldOp({
    required this.fieldName,
    required this.op,
  });

  Map<String, dynamic> toJson() => {
        'fieldName': fieldName,
        'op': op.value,
      };

  factory FieldOp.fromJson(Map<String, dynamic> json) {
    return FieldOp(
      fieldName: json['fieldName'] as String,
      op: FieldUpdateOp.fromValue(json['op'] as String),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FieldOp && fieldName == other.fieldName && op == other.op;

  @override
  int get hashCode => Object.hash(fieldName, op);
}
