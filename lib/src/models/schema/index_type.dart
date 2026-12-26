/// Index algorithms supported by Milvus REST API v2 (2.5 / 2.6 / 3.0).
enum IndexType {
  /// Server-selected optimal index (default on Zilliz Cloud).
  autoIndex('AUTOINDEX'),
  flat('FLAT'),
  ivfFlat('IVF_FLAT'),
  ivfSq8('IVF_SQ8'),
  ivfPq('IVF_PQ'),

  /// 1-bit RaBitQ quantization on IVF. Requires Milvus >= 2.6.
  ivfRabitq('IVF_RABITQ'),

  /// FastScan variant of IVF_RABITQ. Requires Milvus >= 2.6.
  ivfRabitqFastScan('IVF_RABITQ_FASTSCAN'),

  hnsw('HNSW'),

  /// Scalar-quantized HNSW. Requires Milvus >= 2.5.
  hnswSq('HNSW_SQ'),

  /// Product-quantized HNSW. Requires Milvus >= 2.5.
  hnswPq('HNSW_PQ'),

  /// Product residual-quantized HNSW. Requires Milvus >= 2.5.
  hnswPrq('HNSW_PRQ'),

  /// 1-bit RaBitQ quantization on HNSW. Requires Milvus >= 2.6.
  hnswRabitq('HNSW_RABITQ'),

  scann('SCANN'),
  diskAnn('DISKANN'),
  binFlat('BIN_FLAT'),
  binIvfFlat('BIN_IVF_FLAT'),
  sparseInvertedIndex('SPARSE_INVERTED_INDEX'),
  sparseWand('SPARSE_WAND'),
  inverted('INVERTED'),
  bitmap('BITMAP'),
  trie('TRIE'),
  stlSort('STL_SORT'),

  /// Spatial R-Tree index for [DataType.geometry]. Requires Milvus >= 2.6.
  rtree('RTREE'),

  /// N-gram index for substring/pattern matching. Requires Milvus >= 2.6.
  ngram('NGRAM'),

  /// JSON path index for accelerated JSON filtering. Requires Milvus >= 2.6.
  jsonPath('JSON_PATH'),

  gpuIvfFlat('GPU_IVF_FLAT'),
  gpuIvfPq('GPU_IVF_PQ'),
  gpuCagra('GPU_CAGRA'),
  gpuBruteForce('GPU_BRUTE_FORCE');

  const IndexType(this.value);

  /// Wire string used in JSON payloads.
  final String value;

  /// Deserialises from the wire [value] string, throwing [ArgumentError] if unknown.
  static IndexType fromValue(String value) {
    return tryFromValue(value) ??
        (throw ArgumentError('Unknown IndexType: $value'));
  }

  /// Deserialises from the wire [value] string, returning `null` if unknown.
  static IndexType? tryFromValue(String value) {
    for (final e in IndexType.values) {
      if (e.value == value) return e;
    }
    return null;
  }
}
