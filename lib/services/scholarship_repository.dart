// Owner: Member D
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/symbols.dart';
import '../models/scholarship.dart';

/// Loads, validates, and manages the scholarship dataset used to construct
/// Iskope's [MooreMachine].
///
/// Enforces two formal invariants required by the automaton:
/// 1. Cardinality bound: |S| <= [maxScholarships] (30-bit web-safe state mask).
/// 2. Alphabet integrity: every scholarship criterion references a valid layer
///    id in [kLayers] and symbols strictly within that layer's alphabet Σ_i.
class ScholarshipRepository extends ChangeNotifier {
  ScholarshipRepository({List<Scholarship>? initial})
      : _items = <Scholarship>[],
        _loaded = initial != null {
    if (initial != null) {
      _replaceAllValidated(initial);
    }
  }

  /// MooreMachine stores eligibility in an int bitmask (web-safe up to 30).
  static const maxScholarships = 30;
  static const assetPath = 'assets/data/scholarships.json';

  final List<Scholarship> _items;
  bool _loaded;

  List<Scholarship> get scholarships => List.unmodifiable(_items);
  bool get isLoaded => _loaded;

  /// Loads and validates the bundled JSON dataset from [assetPath].
  Future<void> load({AssetBundle? bundle}) async {
    final raw = await (bundle ?? rootBundle).loadString(assetPath);
    loadFromJsonString(raw);
  }

  /// Reloads the bundled asset dataset, discarding any in-memory admin edits.
  Future<void> reset({AssetBundle? bundle}) => load(bundle: bundle);

  /// Parses and validates a JSON array string of scholarships.
  ///
  /// Throws [FormatException] if the JSON structure is invalid, or
  /// [ArgumentError] / [StateError] if automata invariants are violated.
  void loadFromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! List<dynamic>) {
      throw const FormatException(
        'Scholarships JSON root must be a JSON array.',
      );
    }

    final parsed = <Scholarship>[];
    for (var i = 0; i < decoded.length; i++) {
      final entry = decoded[i];
      if (entry is! Map<String, dynamic>) {
        throw FormatException('Scholarship entry at index $i must be an object.');
      }
      parsed.add(Scholarship.fromJson(entry));
    }

    _replaceAllValidated(parsed);
    _loaded = true;
    notifyListeners();
  }

  bool containsId(String id) => _items.any((s) => s.id == id);

  /// Looks up a scholarship by its unique [id], or returns `null`.
  Scholarship? findById(String id) {
    for (final s in _items) {
      if (s.id == id) return s;
    }
    return null;
  }

  void add(Scholarship s) {
    if (_items.length >= maxScholarships) {
      throw StateError('At most $maxScholarships scholarships are supported.');
    }
    validateScholarship(s);
    if (containsId(s.id)) {
      throw ArgumentError('Duplicate scholarship id: ${s.id}');
    }
    _items.add(s);
    notifyListeners();
  }

  void update(String id, Scholarship s) {
    final index = _items.indexWhere((x) => x.id == id);
    if (index < 0) {
      throw ArgumentError('Unknown scholarship id: $id');
    }
    validateScholarship(s);
    if (s.id != id && containsId(s.id)) {
      throw ArgumentError('Duplicate scholarship id: ${s.id}');
    }
    _items[index] = s;
    notifyListeners();
  }

  void remove(String id) {
    final before = _items.length;
    _items.removeWhere((s) => s.id == id);
    if (_items.length != before) {
      notifyListeners();
    }
  }

  /// Validates that [s] has a non-empty id/name and that every criterion uses
  /// only defined layer ids and symbols from Σ.
  static void validateScholarship(
    Scholarship s, {
    List<Layer> layers = kLayers,
  }) {
    if (s.id.trim().isEmpty) {
      throw ArgumentError('Scholarship id cannot be empty.');
    }
    if (s.name.trim().isEmpty) {
      throw ArgumentError('Scholarship name cannot be empty (id: ${s.id}).');
    }

    final validAlphabets = <String, Set<String>>{
      for (final layer in layers) layer.id: layer.alphabet.toSet(),
    };

    for (final entry in s.criteria.entries) {
      final alphabet = validAlphabets[entry.key];
      if (alphabet == null) {
        throw ArgumentError(
          'Unknown layer "${entry.key}" in scholarship "${s.id}".',
        );
      }
      for (final symbol in entry.value) {
        if (!alphabet.contains(symbol)) {
          throw ArgumentError(
            'Invalid symbol "$symbol" for layer "${entry.key}" '
            'in scholarship "${s.id}".',
          );
        }
      }
    }
  }

  /// Serializes one [Scholarship] to the JSON schema stored in [assetPath].
  static Map<String, dynamic> toJson(Scholarship s) {
    final encodedCriteria = <String, List<String>>{};
    for (final layer in kLayers) {
      final accepted = s.criteria[layer.id];
      if (accepted != null && accepted.isNotEmpty) {
        // Preserve canonical layer alphabet order for clean, diff-friendly JSON.
        encodedCriteria[layer.id] = [
          for (final sym in layer.alphabet)
            if (accepted.contains(sym)) sym,
        ];
      }
    }
    return <String, dynamic>{
      'id': s.id,
      'name': s.name,
      'provider': s.provider,
      if (s.type.isNotEmpty) 'type': s.type,
      'criteria': encodedCriteria,
      if (s.notes.isNotEmpty) 'notes': s.notes,
      if (s.requirements.isNotEmpty) 'requirements': s.requirements,
      if (s.benefits.isNotEmpty) 'benefits': s.benefits,
      if (s.link.isNotEmpty) 'link': s.link,
    };
  }

  /// Exports the current in-memory list as pretty-printed JSON so admin edits
  /// can be saved back into `assets/data/scholarships.json`.
  String exportJson() {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert([for (final s in _items) toJson(s)]);
  }

  void _replaceAllValidated(List<Scholarship> incoming) {
    if (incoming.length > maxScholarships) {
      throw StateError(
        'Dataset contains ${incoming.length} scholarships, exceeding the '
        'maximum of $maxScholarships supported by MooreMachine.',
      );
    }

    final seenIds = <String>{};
    for (final s in incoming) {
      validateScholarship(s);
      if (!seenIds.add(s.id)) {
        throw ArgumentError('Duplicate scholarship id in dataset: ${s.id}');
      }
    }

    _items
      ..clear()
      ..addAll(incoming);
  }
}