import '../core/symbols.dart';
import '../models/scholarship.dart';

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

/// One step of a run, for path_trace_screen.
class TraceStep {
  final String layerId;
  final String symbol;
  final MooreState from;
  final MooreState to;
  final List<Scholarship> output; // λ(to)

  const TraceStep(this.layerId, this.symbol, this.from, this.to, this.output);
}

class MooreMachine {
  final List<Scholarship> scholarships;
  final List<Layer> layers;
  late final MooreState q0;
  final Map<MooreState, Map<String, MooreState>> _delta = {};

  MooreMachine(this.scholarships, {this.layers = kLayers})
      : assert(scholarships.length <= 30, 'Max 30 scholarships (web-safe bitmask)') {
    q0 = MooreState(0, (1 << scholarships.length) - 1);
    _build();
  }

  // Build δ by BFS from q0, one layer at a time.
  void _build() {
    final queue = <MooreState>[q0];
    _delta[q0] = {};
    var i = 0;
    while (i < queue.length) {
      final s = queue[i++];
      if (s.layer >= layers.length) continue;
      final layer = layers[s.layer];
      for (final sym in layer.alphabet) {
        final next = MooreState(s.layer + 1, _filter(s.mask, layer.id, sym));
        _delta[s]![sym] = next;
        if (!_delta.containsKey(next)) {
          _delta[next] = {};
          queue.add(next);
        }
      }
    }
  }

  int _filter(int mask, String layerId, String symbol) {
    var out = 0;
    for (var i = 0; i < scholarships.length; i++) {
      if (((mask >> i) & 1) == 1 && scholarships[i].accepts(layerId, symbol)) {
        out |= 1 << i;
      }
    }
    return out;
  }

  /// δ(state, symbol)
  MooreState step(MooreState s, String symbol) {
    final next = _delta[s]?[symbol];
    if (next == null) {
      throw ArgumentError('No transition from $s on "$symbol"');
    }
    return next;
  }

  /// λ(state): scholarships eligible in this state.
  List<Scholarship> output(MooreState s) => [
        for (var i = 0; i < scholarships.length; i++)
          if (((s.mask >> i) & 1) == 1) scholarships[i],
      ];

  /// Run a (possibly partial) input string from q0.
  MooreState run(List<String> input) {
    var s = q0;
    for (final sym in input) {
      s = step(s, sym);
    }
    return s;
  }

  /// Full run with one TraceStep per answered question.
  List<TraceStep> trace(List<String> input) {
    if (input.length != layers.length) {
      throw ArgumentError('Expected ${layers.length} answers, got ${input.length}');
    }
    final steps = <TraceStep>[];
    var s = q0;
    for (var i = 0; i < input.length; i++) {
      final next = step(s, input[i]);
      steps.add(TraceStep(layers[i].id, input[i], s, next, output(next)));
      s = next;
    }
    return steps;
  }

  bool isFinal(MooreState s) => s.layer == layers.length;

  int get stateCount => _delta.length;
  int get finalStateCount => _delta.keys.where(isFinal).length;
  int get transitionCount =>
      _delta.values.fold(0, (sum, m) => sum + m.length);
}