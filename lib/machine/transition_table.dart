

/// q = (layer, mask). layer = questions answered so far,
/// mask = bit i is 1 if scholarships[i] is still eligible.
class MooreState {
  final int layer;
  final int mask;
  const MooreState(this.layer, this.mask);

  @override
  bool operator ==(Object other) =>
      other is MooreState && other.layer == layer && other.mask == mask;

  @override
  int get hashCode => Object.hash(layer, mask);

  @override
  String toString() => 'q$layer:${mask.toRadixString(2)}';
}

/// Stores the transition function δ: Q × Σ → Q.
class TransitionTable {
  final Map<MooreState, Map<String, MooreState>> _delta = {};

  /// Adds [s] to Q. Returns false if it was already there.
  bool addState(MooreState s) {
    if (_delta.containsKey(s)) return false;
    _delta[s] = {};
    return true;
  }

  bool contains(MooreState s) => _delta.containsKey(s);

  /// Records δ(from, symbol) = to. [from] must already be a state.
  void addTransition(MooreState from, String symbol, MooreState to) {
    final row = _delta[from];
    if (row == null) {
      throw StateError('Unknown state $from');
    }
    row[symbol] = to;
  }

  /// δ(s, symbol), or null if undefined.
  MooreState? next(MooreState s, String symbol) => _delta[s]?[symbol];

  /// All transitions leaving [s] (symbol -> target).
  Map<String, MooreState> transitionsFrom(MooreState s) =>
      Map.unmodifiable(_delta[s] ?? const <String, MooreState>{});

  Iterable<MooreState> get states => _delta.keys;

  int get stateCount => _delta.length;

  int get transitionCount =>
      _delta.values.fold(0, (sum, row) => sum + row.length);

  /// Number of states satisfying [test].
  int countStates(bool Function(MooreState) test) =>
      _delta.keys.where(test).length;

  /// One line per transition: "δ(q0:111, Y0) = q1:101".
  String describe() {
    final buf = StringBuffer();
    for (final e in _delta.entries) {
      for (final t in e.value.entries) {
        buf.writeln('δ(${e.key}, ${t.key}) = ${t.value}');
      }
    }
    return buf.toString();
  }
}
