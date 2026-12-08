// Owner: Member D
//
// INTEGRATION PLACEHOLDER written by Member B so the app runs end to end.
// Member D: replace or extend freely, but keep this public API, which
// app.dart and screens/admin/* depend on:
//   ScholarshipRepository.maxScholarships
//   scholarships, isLoaded, load(), containsId(), add(), update(), remove()
//   and that it is a ChangeNotifier (admin screens listen to it).
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/scholarship.dart';

class ScholarshipRepository extends ChangeNotifier {
  ScholarshipRepository({List<Scholarship>? initial})
      : _items = [...?initial],
        _loaded = initial != null;

  /// MooreMachine stores eligibility in an int bitmask (web-safe up to 30).
  static const maxScholarships = 30;
  static const assetPath = 'assets/data/scholarships.json';

  final List<Scholarship> _items;
  bool _loaded;

  List<Scholarship> get scholarships => List.unmodifiable(_items);
  bool get isLoaded => _loaded;

  Future<void> load({AssetBundle? bundle}) async {
    final raw = await (bundle ?? rootBundle).loadString(assetPath);
    final data = jsonDecode(raw) as List<dynamic>;
    _items
      ..clear()
      ..addAll(
        data.map((e) => Scholarship.fromJson(e as Map<String, dynamic>)),
      );
    _loaded = true;
    notifyListeners();
  }

  bool containsId(String id) => _items.any((s) => s.id == id);

  void add(Scholarship s) {
    if (_items.length >= maxScholarships) {
      throw StateError('At most $maxScholarships scholarships are supported');
    }
    if (containsId(s.id)) throw ArgumentError('Duplicate id: ${s.id}');
    _items.add(s);
    notifyListeners();
  }

  void update(String id, Scholarship s) {
    final i = _items.indexWhere((x) => x.id == id);
    if (i < 0) throw ArgumentError('Unknown id: $id');
    _items[i] = s;
    notifyListeners();
  }

  void remove(String id) {
    _items.removeWhere((s) => s.id == id);
    notifyListeners();
  }
}
