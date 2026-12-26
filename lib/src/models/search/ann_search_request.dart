import 'package:meta/meta.dart';

import '../schema/vector_encoding.dart';

/// A single ANN search leg within a [HybridSearchRequest].
@immutable
class AnnSearchRequest {
  /// Query payloads. Each element is one query: a `List<double>` for dense
  /// vectors, a `Map<int, double>` / `Map<String, double>` for sparse, a
  /// `Uint8List` for binary/fp16/bf16, or a `String` for BM25/text search.
  final List<dynamic> data;

  /// Name of the vector field to search.
  final String annsField;

  /// Maximum hits to return from this sub-search before reranking.
  final int limit;

  /// Index-specific search parameters, e.g. `{'metricType': 'COSINE', 'params': {'ef': 64}}`.
  final Map<String, dynamic> searchParams;

  /// Optional scalar pre-filter expression.
  final String? filter;

  /// Partition names to restrict the search to.
  final List<String> partitionNames;

  const AnnSearchRequest({
    required this.data,
    required this.annsField,
    required this.limit,
    this.searchParams = const {},
    this.filter,
    this.partitionNames = const [],
  });

  Map<String, dynamic> toJson() => {
        'data': data.map(VectorEncoding.encodeValue).toList(),
        'annsField': annsField,
        'limit': limit,
        if (searchParams.isNotEmpty) 'searchParams': searchParams,
        if (filter != null && filter!.isNotEmpty) 'filter': filter,
        if (partitionNames.isNotEmpty) 'partitionNames': partitionNames,
      };
}
