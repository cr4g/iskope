class Scholarship {
  final String id;
  final String name;
  final String provider;

  /// layerId -> accepted symbols. Missing or empty = any symbol accepted.
  final Map<String, Set<String>> criteria;

  const Scholarship({
    required this.id,
    required this.name,
    this.provider = '',
    this.criteria = const {},
  });

  bool accepts(String layerId, String symbol) {
    final allowed = criteria[layerId];
    return allowed == null || allowed.isEmpty || allowed.contains(symbol);
  }

  factory Scholarship.fromJson(Map<String, dynamic> json) {
    final raw = (json['criteria'] as Map<String, dynamic>?) ?? {};
    return Scholarship(
      id: json['id'] as String,
      name: json['name'] as String,
      provider: (json['provider'] as String?) ?? '',
      criteria: {
        for (final e in raw.entries)
          e.key: (e.value as List).map((x) => x.toString()).toSet(),
      },
    );
  }
}