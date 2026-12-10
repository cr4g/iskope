// Owner: Member A
import '../core/symbols.dart';
import '../models/scholarship.dart';
import 'transition_table.dart';

/// Builds δ by breadth-first search from q0, one layer at a time.
/// States with the same (layer, mask) are merged automatically.
class MachineBuilder {
  final List<Scholarship> scholarships;
  final List<Layer> layers;

  const MachineBuilder(this.scholarships, {this.layers = kLayers});

  /// q0: no questions answered, every scholarship still eligible.
  MooreState get initialState =>
      MooreState(0, (1 << scholarships.length) - 1);

  /// Keeps the bits of [mask] whose scholarship accepts [symbol] on [layerId].
  int filter(int mask, String layerId, String symbol) {
    var out = 0;
    for (var i = 0; i < scholarships.length; i++) {
      if (((mask >> i) & 1) == 1 && scholarships[i].accepts(layerId, symbol)) {
        out |= 1 << i;
      }
    }
    return out;
  }

  TransitionTable build() {
    final table = TransitionTable();
    final q0 = initialState;
    final queue = <MooreState>[q0];
    table.addState(q0);
    var i = 0;
    while (i < queue.length) {
      final s = queue[i++];
      if (s.layer >= layers.length) continue;
      final layer = layers[s.layer];
      for (final sym in layer.alphabet) {
        final next = MooreState(s.layer + 1, filter(s.mask, layer.id, sym));
        table.addTransition(s, sym, next);
        if (table.addState(next)) queue.add(next);
      }
    }
    return table;
  }
}
