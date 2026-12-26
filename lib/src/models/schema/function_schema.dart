import 'package:meta/meta.dart';

/// Server-side function types supported by Milvus (Requires Milvus >= 2.5).
enum FunctionType {
  /// Built-in BM25 full-text sparse embedding generator (Milvus >= 2.5).
  bm25('BM25'),

  /// Data-in, data-out text embedding via external providers (Milvus >= 2.6).
  textEmbedding('TextEmbedding'),

  /// Search-time reranker (decay / boost / model). Requires Milvus >= 2.6.
  rerank('Rerank'),

  /// MinHash signature generator (Milvus >= 2.6).
  minHash('MinHash'),

  /// Molecular fingerprint generator (Milvus >= 3.0).
  molFingerprint('MolFingerprint');

  const FunctionType(this.value);

  /// Wire string used in JSON payloads.
  final String value;

  /// Deserialises from the wire [value] string.
  static FunctionType fromValue(String value) {
    return tryFromValue(value) ??
        (throw ArgumentError('Unknown FunctionType: $value'));
  }

  /// Deserialises from the wire [value] string, returning `null` if unknown.
  static FunctionType? tryFromValue(String value) {
    for (final e in FunctionType.values) {
      if (e.value == value) return e;
    }
    return null;
  }
}

/// Decay curve shapes for [FunctionSchema.decay] (Requires Milvus >= 2.6).
enum DecayFunction {
  gauss('gauss'),
  exp('exp'),
  linear('linear');

  const DecayFunction(this.value);

  final String value;
}

/// Server-side function definition attached to a [CollectionSchema] or
/// [FunctionScore] (Requires Milvus >= 2.5).
@immutable
class FunctionSchema {
  final String name;
  final FunctionType type;
  final List<String> inputFieldNames;
  final List<String> outputFieldNames;
  final String description;
  final Map<String, dynamic> params;

  const FunctionSchema({
    required this.name,
    required this.type,
    this.inputFieldNames = const [],
    this.outputFieldNames = const [],
    this.description = '',
    this.params = const {},
  });

  /// Convenience constructor for a BM25 full-text search function (Milvus >= 2.5).
  factory FunctionSchema.bm25({
    required String name,
    required String inputFieldName,
    required String outputFieldName,
    String description = '',
    Map<String, dynamic> params = const {},
  }) {
    return FunctionSchema(
      name: name,
      type: FunctionType.bm25,
      inputFieldNames: [inputFieldName],
      outputFieldNames: [outputFieldName],
      description: description,
      params: params,
    );
  }

  /// Convenience constructor for a server-side text embedding function (Milvus >= 2.6).
  factory FunctionSchema.textEmbedding({
    required String name,
    required String inputFieldName,
    required String outputFieldName,
    required String provider,
    required String modelName,
    Map<String, dynamic> extraParams = const {},
    String description = '',
  }) {
    return FunctionSchema(
      name: name,
      type: FunctionType.textEmbedding,
      inputFieldNames: [inputFieldName],
      outputFieldNames: [outputFieldName],
      description: description,
      params: {
        'provider': provider,
        'model_name': modelName,
        ...extraParams,
      },
    );
  }

  /// Convenience constructor for a decay reranking function inside [FunctionScore]
  /// (Requires Milvus >= 2.6).
  factory FunctionSchema.decay({
    required String name,
    required String fieldName,
    required DecayFunction function,
    required num origin,
    required num scale,
    num? offset,
    double? decay,
    String description = '',
  }) {
    return FunctionSchema(
      name: name,
      type: FunctionType.rerank,
      inputFieldNames: [fieldName],
      description: description,
      params: {
        'reranker': 'decay',
        'function': function.value,
        'origin': origin,
        'scale': scale,
        if (offset != null) 'offset': offset,
        if (decay != null) 'decay': decay,
      },
    );
  }

  /// Convenience constructor for a metadata boost reranking function inside
  /// [FunctionScore] (Requires Milvus >= 2.6).
  factory FunctionSchema.boost({
    required String name,
    required String filter,
    required double weight,
    String description = '',
  }) {
    return FunctionSchema(
      name: name,
      type: FunctionType.rerank,
      description: description,
      params: {
        'reranker': 'boost',
        'filter': filter,
        'weight': weight,
      },
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'type': type.value,
        'inputFieldNames': inputFieldNames,
        'outputFieldNames': outputFieldNames,
        if (description.isNotEmpty) 'description': description,
        if (params.isNotEmpty) 'params': params,
      };

  factory FunctionSchema.fromJson(Map<String, dynamic> json) {
    return FunctionSchema(
      name: json['name'] as String,
      type: FunctionType.fromValue(json['type'] as String),
      inputFieldNames:
          (json['inputFieldNames'] as List<dynamic>? ?? []).cast<String>(),
      outputFieldNames:
          (json['outputFieldNames'] as List<dynamic>? ?? []).cast<String>(),
      description: json['description'] as String? ?? '',
      params: (json['params'] as Map<String, dynamic>?) ?? const {},
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FunctionSchema &&
          name == other.name &&
          type == other.type &&
          description == other.description &&
          _listEquals(inputFieldNames, other.inputFieldNames) &&
          _listEquals(outputFieldNames, other.outputFieldNames) &&
          _mapEquals(params, other.params);

  @override
  int get hashCode => Object.hash(
        name,
        type,
        description,
        Object.hashAll(inputFieldNames),
        Object.hashAll(outputFieldNames),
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
