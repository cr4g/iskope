class Scholarship {
  final String id;
  final String name;
  final String provider;

  /// layerId -> accepted symbols. Missing or empty = any symbol accepted.
  final Map<String, Set<String>> criteria;

  // ---- Display-only details (not used by the Moore machine) ----

  /// e.g. "National", "Private", "Local (LGU)".
  final String type;

  /// Original wording of a criterion, keyed by layer id
  /// (e.g. {'gwa': 'At least 85%', 'residency': 'Pasig resident'}).
  final Map<String, String> notes;

  /// Documents and other requirements shown to the student.
  final List<String> requirements;

  final String benefits;

  /// Official page or announcement. Empty if unknown.
  final String link;

  const Scholarship({
    required this.id,
    required this.name,
    this.provider = '',
    this.criteria = const {},
    this.type = '',
    this.notes = const {},
    this.requirements = const [],
    this.benefits = '',
    this.link = '',
  });

  bool accepts(String layerId, String symbol) {
    final allowed = criteria[layerId];
    return allowed == null || allowed.isEmpty || allowed.contains(symbol);
  }

  /// Copy with some fields replaced. Used by the admin form so that editing
  /// the machine criteria does not wipe the display-only details.
  Scholarship copyWith({
    String? id,
    String? name,
    String? provider,
    Map<String, Set<String>>? criteria,
    String? type,
    Map<String, String>? notes,
    List<String>? requirements,
    String? benefits,
    String? link,
  }) {
    return Scholarship(
      id: id ?? this.id,
      name: name ?? this.name,
      provider: provider ?? this.provider,
      criteria: criteria ?? this.criteria,
      type: type ?? this.type,
      notes: notes ?? this.notes,
      requirements: requirements ?? this.requirements,
      benefits: benefits ?? this.benefits,
      link: link ?? this.link,
    );
  }

  factory Scholarship.fromJson(Map<String, dynamic> json) {
    final raw = (json['criteria'] as Map<String, dynamic>?) ?? {};
    final rawNotes = (json['notes'] as Map<String, dynamic>?) ?? {};
    final rawReq = (json['requirements'] as List?) ?? const [];
    return Scholarship(
      id: json['id'] as String,
      name: json['name'] as String,
      provider: (json['provider'] as String?) ?? '',
      criteria: {
        for (final e in raw.entries)
          e.key: (e.value as List).map((x) => x.toString()).toSet(),
      },
      type: (json['type'] as String?) ?? '',
      notes: {for (final e in rawNotes.entries) e.key: e.value.toString()},
      requirements: rawReq.map((x) => x.toString()).toList(),
      benefits: (json['benefits'] as String?) ?? '',
      link: (json['link'] as String?) ?? '',
    );
  }
}
