import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iskope/core/theme.dart';
import 'package:iskope/machine/moore_machine.dart';
import 'package:iskope/services/scholarship_repository.dart';
import 'package:iskope/widgets/explorer/automata_explorer.dart';
import 'package:iskope/widgets/explorer/explorer_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MooreMachine machine;
  late ExplorerModel model;
  setUpAll(() async {
    final repo = ScholarshipRepository();
    await repo.load();
    machine = MooreMachine(repo.scholarships);
    model = ExplorerModel(machine);
  });

  const sample = ['Y0', 'H', 'I1', 'QC', 'CS_IT'];

  Future<void> pumpExplorer(
    WidgetTester tester, {
    Size size = const Size(1366, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: AutomataExplorer(machine: machine),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String text(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key(key))).data!;

  String status(WidgetTester tester) => text(tester, 'trace-status');

  Future<void> press(WidgetTester tester, String key) async {
    final f = find.byKey(Key(key));
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pump();
  }

  group('model (real data)', () {
    test('406 states, 1035 transitions, 271 final', () {
      expect(model.byLayer.map((l) => l.length), [1, 4, 10, 28, 92, 271]);
      expect(model.states.length, 406);
      expect(machine.finalStateCount, 271);
      expect(model.transitionCount, machine.transitionCount);
      expect(model.transitionCount, 1035);
      expect(model.rowsByQuestion.map((r) => r.length).last, 736);
      expect(model.unmergedTotal, 3711);
    });

    test('state names are unique and follow layer.index', () {
      final names = model.states.map(model.name).toList();
      expect(names.toSet().length, names.length);
      expect(names.first, 'q0');
      expect(model.byLayer[1].map(model.name), [
        'q1.0',
        'q1.1',
        'q1.2',
        'q1.3',
      ]);
      expect(model.name(model.byLayer[5].last), 'q5.270');
    });

    test('q0 year options, with Y3 and Y4 merged into q1.3', () {
      final options = {
        for (final r in model.rowsFrom(machine.q0))
          r.symbol: model.nameWithLeft(r.to),
      };
      expect(options, {
        'Y0': 'q1.0 (15)',
        'Y1': 'q1.1 (11)',
        'Y2': 'q1.2 (12)',
        'Y3': 'q1.3 (10)',
        'Y4': 'q1.3 (10)',
      });
    });

    test('sample trace: names, counts and removals', () {
      final steps = machine.trace(sample);
      final rows = [for (final t in steps) model.row(t.from, t.symbol)];
      expect(rows.map((r) => model.name(r.from)), [
        'q0',
        'q1.0',
        'q2.0',
        'q3.0',
        'q4.0',
      ]);
      expect(rows.map((r) => model.name(r.to)), [
        'q1.0',
        'q2.0',
        'q3.0',
        'q4.0',
        'q5.0',
      ]);
      expect(rows.map((r) => model.left(r.to)), [15, 15, 15, 8, 8]);
      expect(rows[0].removed.map((s) => s.id), ['dost_sei_jlss']);
      for (final i in [1, 2, 4]) {
        expect(rows[i].removed, isEmpty);
      }
      expect(rows[3].removed.map((s) => s.id), [
        'pasig_city_scholarship',
        'lani_taguig',
        'dr_pio_valenzuela',
        'makati_college',
        'muntinlupa_cares',
        'paranaque_tefap',
        'iskolar_ni_gob_sap',
      ]);
      expect(machine.output(rows.last.to).map((s) => s.id), [
        'ched_unifast_tes',
        'ched_cmsp',
        'dost_sei_undergrad',
        'gbf_stem',
        'ayala_u_go',
        'clfi_nationwide',
        'owwa_edsp',
        'qc_academic',
      ]);
    });

    test('third sample ends with no matches', () {
      expect(machine.output(machine.run(AutomataExplorer.samples[2])), isEmpty);
    });
  });

  group('explorer widget', () {
    testWidgets('renders caption, stats and both tables', (tester) async {
      await pumpExplorer(tester);
      expect(find.text('Moore Trace'), findsOneWidget);
      expect(find.text(kTableCaption), findsNWidgets(2));
      expect(
        text(tester, 'delta-stats'),
        '406 states · 1,035 transitions · 271 final',
      );
      expect(status(tester), startsWith('Step 0 of 5'));
    });

    testWidgets('trace rows match machine.trace() for the sample', (
      tester,
    ) async {
      await pumpExplorer(tester);
      final steps = machine.trace(sample);
      for (var i = 0; i < steps.length; i++) {
        expect(
          text(tester, 'trace-from-$i'),
          model.nameWithLeft(steps[i].from),
        );
        expect(
          text(tester, 'trace-input-$i'),
          '${steps[i].layerId} = ${steps[i].symbol}',
        );
        expect(text(tester, 'trace-to-$i'), model.nameWithLeft(steps[i].to));
      }
      expect(text(tester, 'trace-from-0'), 'q0 (16)');
      expect(text(tester, 'trace-to-3'), 'q4.0 (8)');
      expect(text(tester, 'trace-removed-1'), 'none');
    });

    testWidgets('q0 options show Y3 and Y4 merged', (tester) async {
      await pumpExplorer(tester);
      expect(text(tester, 'choice-0-Y3'), 'q1.3 (10)');
      expect(text(tester, 'choice-0-Y4'), 'q1.3 (10)');
      expect(find.textContaining('Y3 and Y4 both go to q1.3'), findsOneWidget);
    });

    testWidgets('δ table: all rows per question sum to the transition count', (
      tester,
    ) async {
      await pumpExplorer(tester);
      var total = 0;
      for (var q = 1; q <= 5; q++) {
        await press(tester, 'delta-q$q');
        final count = text(tester, 'delta-row-count');
        final all = int.parse(count.split(' of ').last.split(' ').first);
        expect(count, startsWith('$all of $all'));
        total += all;
      }
      expect(total, machine.transitionCount);
    });

    testWidgets('δ table: only-path and filter narrow the rows', (
      tester,
    ) async {
      await pumpExplorer(tester);
      expect(text(tester, 'delta-row-count'), '5 of 5 rows'); // Q1
      await press(tester, 'delta-only-path');
      expect(text(tester, 'delta-row-count'), '1 of 5 rows');
      await press(tester, 'delta-only-path');
      await tester.enterText(find.byKey(const Key('delta-filter')), 'q1.3');
      await tester.pump();
      expect(text(tester, 'delta-row-count'), '2 of 5 rows');
    });

    testWidgets('Next advances one step and the δ table follows', (
      tester,
    ) async {
      await pumpExplorer(tester);
      for (var i = 0; i < 4; i++) {
        await press(tester, 'trace-next');
      }
      expect(status(tester), startsWith('Step 4 of 5'));
      expect(status(tester), contains('state q4.0'));
      // Q4 has one row per (q3 state, residency): 28 × 9.
      expect(text(tester, 'delta-row-count'), '252 of 252 rows');
    });

    testWidgets('Reset returns to q0', (tester) async {
      await pumpExplorer(tester);
      await press(tester, 'trace-next');
      await press(tester, 'trace-next');
      await press(tester, 'trace-reset');
      expect(status(tester), startsWith('Step 0 of 5'));
      expect(status(tester), contains('state q0 '));
    });

    testWidgets('sample ends at layer 5 with λ matching the machine', (
      tester,
    ) async {
      await pumpExplorer(tester);
      for (var i = 0; i < 5; i++) {
        await press(tester, 'trace-next');
      }
      expect(status(tester), contains('state q5.0 · layer 5'));
      final expected = machine.output(machine.run(sample)).length;
      expect(int.parse(text(tester, 'trace-output-count')), expected);
    });

    testWidgets('tapping a state shows its details', (tester) async {
      await pumpExplorer(tester);
      await press(tester, 'trace-to-0');
      expect(find.byKey(const Key('state-details')), findsOneWidget);
    });

    testWidgets('what-if replaces one answer', (tester) async {
      await pumpExplorer(tester);
      await press(tester, 'try-0-Y3');
      expect(status(tester), contains('state q1.3'));
      expect(
        find.textContaining('What if: Y3, H, I1, QC, CS_IT'),
        findsOneWidget,
      );
    });

    testWidgets('Play advances on its own and can be paused', (tester) async {
      await pumpExplorer(tester);
      await press(tester, 'trace-play');
      await tester.pump(const Duration(milliseconds: 850));
      expect(status(tester), startsWith('Step 1 of 5'));
      await press(tester, 'trace-play');
      await tester.pump(const Duration(seconds: 2));
      expect(status(tester), startsWith('Step 1 of 5'));
    });

    testWidgets('renders at phone width without overflow', (tester) async {
      await pumpExplorer(tester, size: const Size(390, 844));
      expect(tester.takeException(), isNull);
      expect(find.text('Moore Trace'), findsOneWidget);
    });
  });
}
