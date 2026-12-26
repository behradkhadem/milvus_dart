/// Distance/similarity metrics supported by Milvus REST API v2 (2.5 / 2.6 / 3.0).
enum MetricType {
  l2('L2'),
  ip('IP'),
  cosine('COSINE'),
  jaccard('JACCARD'),
  hamming('HAMMING'),

  /// Full-text BM25 relevance metric for sparse vectors. Requires Milvus >= 2.5.
  bm25('BM25'),

  /// MaxSim metric for multi-vector / StructArray fields. Requires Milvus >= 2.6.
  maxSim('MAX_SIM'),
  maxSimCosine('MAX_SIM_COSINE'),
  maxSimIp('MAX_SIM_IP'),
  maxSimL2('MAX_SIM_L2'),

  /// Empty metric type returned by scalar indexes (INVERTED, BITMAP, RTREE, etc.).
  none('');

  const MetricType(this.value);

  /// Wire string used in JSON payloads.
  final String value;

  /// Deserialises from the wire [value] string, throwing [ArgumentError] if unknown.
  static MetricType fromValue(String value) {
    return tryFromValue(value) ??
        (throw ArgumentError('Unknown MetricType: $value'));
  }

  /// Deserialises from the wire [value] string, returning `null` if unknown.
  static MetricType? tryFromValue(String value) {
    for (final e in MetricType.values) {
      if (e.value == value) return e;
    }
    return null;
  }
}
