import '../core/symbols.dart';
import '../models/scholarship.dart';
import 'machine_builder.dart';
import 'transition_table.dart';
export 'transition_table.dart' show MooreState, TransitionTable;

/// One step of a run, for path_trace_screen.
class TraceStep {
  final String layerId;
  final String symbol;
  final MooreState from;
  final MooreState to;
  final List<Scholarship> output; // λ(to)

  const TraceStep(this.layerId, this.symbol, this.from, this.to, this.output);
}

/// M = (Q, Σ, Δ, δ, λ, q0). δ comes from [MachineBuilder]; λ(q) is the list
/// of scholarships whose bit is set in q's mask.
class MooreMachine {
  final List<Scholarship> scholarships;
  final List<Layer> layers;
  final MooreState q0;
  final TransitionTable _table;

  MooreMachine._(this.scholarships, this.layers, this.q0, this._table);

  factory MooreMachine(
    List<Scholarship> scholarships, {
    List<Layer> layers = kLayers,
  }) {
    assert(scholarships.length <= 30, 'Max 30 scholarships (web-safe bitmask)');
    final builder = MachineBuilder(scholarships, layers: layers);
    return MooreMachine._(
      scholarships,
      layers,
      builder.initialState,
      builder.build(),
    );
  }

  /// δ(state, symbol)
  MooreState step(MooreState s, String symbol) {
    final next = _table.next(s, symbol);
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
      throw ArgumentError(
        'Expected ${layers.length} answers, got ${input.length}',
      );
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

  /// Q, in the order the builder found them (layer by layer). Read-only.
  Iterable<MooreState> get states => _table.states;

  /// All transitions leaving [s] (symbol -> target). Read-only.
  Map<String, MooreState> transitionsFrom(MooreState s) =>
      _table.transitionsFrom(s);

  int get stateCount => _table.stateCount;
  int get finalStateCount => _table.countStates(isFinal);
  int get transitionCount => _table.transitionCount;

  /// Every transition of δ, one per line (for the presentation).
  String describeTransitions() => _table.describe();
}
