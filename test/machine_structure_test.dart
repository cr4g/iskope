// Owner: Member A
import 'package:flutter_test/flutter_test.dart';
import 'package:iskope/core/symbols.dart';
import 'package:iskope/machine/machine_builder.dart';
import 'package:iskope/machine/moore_machine.dart';
import 'package:iskope/services/scholarship_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TransitionTable', () {
    test('stores states and transitions', () {
      final t = TransitionTable();
      const q0 = MooreState(0, 3);
      const q1 = MooreState(1, 1);
      expect(t.addState(q0), isTrue);
      expect(t.addState(q0), isFalse);
      t.addState(q1);
      t.addTransition(q0, 'a', q1);
      t.addTransition(q0, 'b', q1);

      expect(t.next(q0, 'a'), q1);
      expect(t.next(q0, 'z'), isNull);
      expect(t.next(q1, 'a'), isNull);
      expect(t.transitionsFrom(q0), {'a': q1, 'b': q1});
      expect(t.stateCount, 2);
      expect(t.transitionCount, 2);
      expect(t.countStates((s) => s.layer == 1), 1);
      expect(t.describe().trim().split('\n'), hasLength(2));
    });

    test('rejects transitions from unknown states', () {
      final t = TransitionTable();
      expect(
        () => t.addTransition(const MooreState(0, 1), 'a',
            const MooreState(1, 1)),
        throwsStateError,
      );
    });
  });

  group('MachineBuilder', () {
    late ScholarshipRepository repo;
    setUpAll(() async {
      repo = ScholarshipRepository();
      await repo.load();
    });

    test('q0 has every bit set and filter keeps only accepting bits', () {
      final b = MachineBuilder(repo.scholarships);
      final n = repo.scholarships.length;
      expect(b.initialState, MooreState(0, (1 << n) - 1));
      final mask = b.filter(b.initialState.mask, 'gwa', 'L');
      for (var i = 0; i < n; i++) {
        expect(((mask >> i) & 1) == 1,
            repo.scholarships[i].accepts('gwa', 'L'));
      }
    });

    test('build() covers every symbol of every non-final state', () {
      final t = MachineBuilder(repo.scholarships).build();
      for (final s in t.states) {
        final row = t.transitionsFrom(s);
        if (s.layer == kLayers.length) {
          expect(row, isEmpty);
        } else {
          expect(row.keys.toSet(), kLayers[s.layer].alphabet.toSet());
        }
      }
    });

    test('MooreMachine equals a plain filter on every input', () {
      final m = MooreMachine(repo.scholarships);
      var count = 0;
      void walk(int depth, List<String> input) {
        if (depth == kLayers.length) {
          count++;
          final expected = [
            for (final s in repo.scholarships)
              if (Iterable.generate(kLayers.length)
                  .every((i) => s.accepts(kLayers[i].id, input[i])))
                s.id,
          ];
          expect(m.output(m.run(input)).map((s) => s.id).toList(), expected,
              reason: input.join(' '));
          return;
        }
        for (final sym in kLayers[depth].alphabet) {
          walk(depth + 1, [...input, sym]);
        }
      }

      walk(0, const []);
      expect(count, 3240);
    });
  });
}
