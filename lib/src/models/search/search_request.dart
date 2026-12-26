import 'package:meta/meta.dart';

import '../schema/vector_encoding.dart';
import 'function_score.dart';

/// Parameters for an ANN vector or full-text search.
///
/// For dense float32 vectors, pass [vectors]. For full-text BM25 / embedding
/// queries (`List<String>`), sparse vectors (`List<Map<int, double>>`),
/// binary/float16/bfloat16 vectors (`List<Uint8List>`), or int8 vectors
/// (`List<Int8List>`), pass [data] instead.
///
/// Note: `offset + limit` must be ≤ 16,384 (enforced server-side).
@immutable
class SearchRequest {
  final String collectionName;

  /// Dense float32 query vectors (one inner list per query).
  final List<List<double>> vectors;

  /// Optional non-float query payloads (e.g. raw text strings for BM25 /
  /// TextEmbedding, sparse maps, binary/fp16/int8 vectors). When non-null,
  /// takes precedence over [vectors].
  final List<Object>? data;

  final String? annsField;
  final String? filter;
  final int limit;
  final int offset;
  final List<String> outputFields;

  /// Index-specific search parameters, e.g. `{"metricType": "COSINE", "params": {"ef": 64}}`.
  final Map<String, dynamic> searchParams;

  final List<String> partitionNames;
  final String? groupByField;

  /// Number of decimal places to round distances. `-1` means no rounding.
  final int roundDecimal;

  /// Server-side decay / boost score reranking (Requires Milvus >= 2.6).
  final FunctionScore? functionScore;

  /// Server-side ordering fields, e.g. `['timestamp:desc']` (Requires Milvus >= 3.0).
  final List<String> orderByFields;

  /// Optional consistency level override (`'Strong'`, `'Session'`, `'Bounded'`, `'Eventually'`).
  final String? consistencyLevel;

  final String? dbName;

  const SearchRequest({
    required this.collectionName,
    this.vectors = const [],
    this.data,
    this.annsField,
    this.filter,
    this.limit = 10,
    this.offset = 0,
    this.outputFields = const [],
    this.searchParams = const {},
    this.partitionNames = const [],
    this.groupByField,
    this.roundDecimal = -1,
    this.functionScore,
    this.orderByFields = const [],
    this.consistencyLevel,
    this.dbName,
  });

  Map<String, dynamic> toJson() {
    final encodedData =
        data != null ? data!.map(VectorEncoding.encodeValue).toList() : vectors;
    return {
      'collectionName': collectionName,
      'data': encodedData,
      if (annsField != null) 'annsField': annsField,
      if (filter != null && filter!.isNotEmpty) 'filter': filter,
      'limit': limit,
      if (offset != 0) 'offset': offset,
      if (outputFields.isNotEmpty) 'outputFields': outputFields,
      if (searchParams.isNotEmpty) 'searchParams': searchParams,
      if (partitionNames.isNotEmpty) 'partitionNames': partitionNames,
      if (groupByField != null) 'groupByField': groupByField,
      if (roundDecimal != -1) 'roundDecimal': roundDecimal,
      if (functionScore != null) 'functionScore': functionScore!.toJson(),
      if (orderByFields.isNotEmpty) 'orderByFields': orderByFields,
      if (consistencyLevel != null) 'consistencyLevel': consistencyLevel,
      if (dbName != null) 'dbName': dbName,
    };
  }
}
