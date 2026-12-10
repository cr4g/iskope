import 'dart:math' as math;

import '../../machine/moore_machine.dart';
import '../../models/scholarship.dart';

/// One transition δ(from, symbol) = to, with what it removes.
class DeltaRow {
  const DeltaRow(this.from, this.symbol, this.to, this.removed);

  final MooreState from;
  final String symbol;
  final MooreState to;

  /// Scholarships in λ(from) that are not in λ(to).
  final List<Scholarship> removed;

  /// 1-based question number (Q1..Q5) this transition answers.
  int get question => from.layer + 1;
}

/// Read-only view of a [MooreMachine] for the Automata Explorer:
/// unique state names, the whole transition table and statistics.
/// Built once per machine; nothing here changes δ or λ.
class ExplorerModel {
  factory ExplorerModel(MooreMachine machine) {
    final states = machine.states.toList(growable: false);
    final byLayer = List.generate(
      machine.layers.length + 1,
      (_) => <MooreState>[],
    );
    final index = <MooreState, int>{};
    for (final s in states) {
      index[s] = byLayer[s.layer].length;
      byLayer[s.layer].add(s);
    }

    final rows = List.generate(machine.layers.length, (_) => <DeltaRow>[]);
    final lookup = <MooreState, Map<String, DeltaRow>>{};
    for (final s in states) {
      final out = lookup[s] = <String, DeltaRow>{};
      for (final t in machine.transitionsFrom(s).entries) {
        final gone = s.mask & ~t.value.mask;
        final row = DeltaRow(s, t.key, t.value, [
          for (var i = 0; i < machine.scholarships.length; i++)
            if (((gone >> i) & 1) == 1) machine.scholarships[i],
        ]);
        rows[s.layer].add(row);
        out[t.key] = row;
      }
    }
    return ExplorerModel._(machine, states, byLayer, index, rows, lookup);
  }

  ExplorerModel._(
    this.machine,
    this.states,
    this.byLayer,
    this._index,
    this.rowsByQuestion,
    this._lookup,
  );

  final MooreMachine machine;

  /// Q in builder (BFS) order.
  final List<MooreState> states;

  /// States grouped by layer 0..n, each in BFS order.
  final List<List<MooreState>> byLayer;

  final Map<MooreState, int> _index;

  /// rowsByQuestion[k] = every transition answering question k+1,
  /// in BFS order of the source state and alphabet order of the symbol.
  final List<List<DeltaRow>> rowsByQuestion;

  final Map<MooreState, Map<String, DeltaRow>> _lookup;

  int get transitionCount =>
      rowsByQuestion.fold(0, (sum, rows) => sum + rows.length);

  /// Unique name: q0, then `q{layer}.{index}` in BFS build order.
  String name(MooreState s) => s.layer == 0 ? 'q0' : 'q${s.layer}.${_index[s]}';

  /// Number of scholarships inside [s] (|λ(s)|).
  int left(MooreState s) => machine.output(s).length;

  /// "q1.0 (15)".
  String nameWithLeft(MooreState s) => '${name(s)} (${left(s)})';

  /// The δ row for (from, symbol).
  DeltaRow row(MooreState from, String symbol) => _lookup[from]![symbol]!;

  /// Outgoing δ rows of [s], alphabet order. Empty for final states.
  List<DeltaRow> rowsFrom(MooreState s) =>
      _lookup[s]?.values.toList(growable: false) ?? const [];

  int get bitCount => machine.scholarships.length;

  /// Mask as fixed-width bits, bit (n-1) on the left, bit 0 on the right.
  String bits(MooreState s) =>
      s.mask.toRadixString(2).padLeft(math.max(bitCount, 1), '0');

  /// Nodes per layer if equal answer paths were NOT merged (a decision tree):
  /// 1, |Σ1|, |Σ1|·|Σ2|, ...
  List<int> get unmergedPerLayer {
    final out = <int>[1];
    for (final layer in machine.layers) {
      out.add(out.last * layer.alphabet.length);
    }
    return out;
  }

  int get unmergedTotal => unmergedPerLayer.fold(0, (a, b) => a + b);
}

/// 1035 -> "1,035".
String groupDigits(int n) =>
    n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
