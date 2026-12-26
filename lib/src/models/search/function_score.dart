import 'package:meta/meta.dart';

import '../schema/function_schema.dart';

/// Score-adjustment configuration for search and hybrid search using server-side
/// reranking functions such as decay and boost (Requires Milvus >= 2.6).
@immutable
class FunctionScore {
  /// Reranking functions (e.g. [FunctionSchema.decay], [FunctionSchema.boost]).
  final List<FunctionSchema> functions;

  /// Optional score-combining parameters (e.g. `{'boost_mode': 'Multiply', 'function_mode': 'Sum'}`).
  final Map<String, dynamic> params;

  const FunctionScore({
    required this.functions,
    this.params = const {},
  });

  Map<String, dynamic> toJson() => {
        'functions': functions.map((f) => f.toJson()).toList(),
        if (params.isNotEmpty) 'params': params,
      };

  factory FunctionScore.fromJson(Map<String, dynamic> json) {
    return FunctionScore(
      functions: (json['functions'] as List<dynamic>? ?? [])
          .map((f) => FunctionSchema.fromJson(f as Map<String, dynamic>))
          .toList(),
      params: (json['params'] as Map<String, dynamic>?) ?? const {},
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FunctionScore &&
          _listEquals(functions, other.functions) &&
          _mapEquals(params, other.params);

  @override
  int get hashCode => Object.hash(
        Object.hashAll(functions),
        Object.hashAll(params.entries.map((e) => Object.hash(e.key, e.value))),
      );

  static bool _listEquals<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static bool _mapEquals(Map<String, dynamic> a, Map<String, dynamic> b) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      if (!b.containsKey(entry.key) || b[entry.key] != entry.value) {
        return false;
      }
    }
    return true;
  }
}
