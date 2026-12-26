import 'package:meta/meta.dart';

import 'ann_search_request.dart';
import 'function_score.dart';
import 'reranker.dart';

/// Request for a hybrid (multi-vector) ANN search with reranking.
///
/// Combine dense and sparse vector searches and merge results with a
/// [Reranker] and/or [FunctionScore] (Milvus >= 2.6).
@immutable
class HybridSearchRequest {
  final String collectionName;

  /// One [AnnSearchRequest] per vector field to search.
  final List<AnnSearchRequest> searches;

  /// Strategy to merge results from [searches] (`WeightedRanker` or `RRFRanker`).
  final Reranker? reranker;

  /// Server-side decay / boost score reranking (Requires Milvus >= 2.6).
  final FunctionScore? functionScore;

  /// Number of final results to return after reranking.
  final int limit;

  final List<String> outputFields;

  /// Server-side ordering fields, e.g. `['timestamp:desc']` (Requires Milvus >= 3.0).
  final List<String> orderByFields;

  final String? dbName;

  const HybridSearchRequest({
    required this.collectionName,
    required this.searches,
    this.reranker,
    this.functionScore,
    required this.limit,
    this.outputFields = const [],
    this.orderByFields = const [],
    this.dbName,
  });

  Map<String, dynamic> toJson() => {
        'collectionName': collectionName,
        'search': searches.map((s) => s.toJson()).toList(),
        if (reranker != null) 'rerank': reranker!.toJson(),
        if (functionScore != null) 'functionScore': functionScore!.toJson(),
        'limit': limit,
        if (outputFields.isNotEmpty) 'outputFields': outputFields,
        if (orderByFields.isNotEmpty) 'orderByFields': orderByFields,
        if (dbName != null) 'dbName': dbName,
      };
}
