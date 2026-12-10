// Owner: Member D
import 'package:flutter_test/flutter_test.dart';
import 'package:iskope/core/symbols.dart';
import 'package:iskope/machine/moore_machine.dart';
import 'package:iskope/models/scholarship.dart';
import 'package:iskope/services/input_encoder.dart';
import 'package:iskope/services/scholarship_repository.dart';

void main() {
  group('InputEncoder UI metadata', () {
    test('every layer in kLayers has a prompt and readable symbol labels', () {
      for (final layer in kLayers) {
        expect(InputEncoder.prompt(layer.id), isNotEmpty);
        for (final sym in layer.alphabet) {
          expect(InputEncoder.label(layer.id, sym), isNotEmpty);
        }
      }
    });

    test('GWA and Income hints expose finalized ranges (no TBD placeholders)', () {
      for (final sym in const ['H', 'M', 'L']) {
        final hint = InputEncoder.hint('gwa', sym);
        expect(hint, isNotNull);
        expect(hint, isNot(contains('TBD')));
      }
      for (final sym in const ['I1', 'I2', 'I3']) {
        final hint = InputEncoder.hint('income', sym);
        expect(hint, isNotNull);
        expect(hint, isNot(contains('TBD')));
      }
    });
  });

  group('InputEncoder.encodeYear', () {
    test('maps 0..4+ to Y0..Y4', () {
      expect(InputEncoder.encodeYear(0), 'Y0');
      expect(InputEncoder.encodeYear(1), 'Y1');
      expect(InputEncoder.encodeYear(2), 'Y2');
      expect(InputEncoder.encodeYear(3), 'Y3');
      expect(InputEncoder.encodeYear(4), 'Y4');
      expect(InputEncoder.encodeYear(5), 'Y4');
    });

    test('rejects negative year level', () {
      expect(() => InputEncoder.encodeYear(-1), throwsArgumentError);
    });
  });

  group('InputEncoder.encodeGwa', () {
    test('1.00–5.00 scale boundaries partition [1.00, 3.00]', () {
      expect(InputEncoder.encodeGwa(1.00, GwaScale.fivePoint), 'H');
      expect(InputEncoder.encodeGwa(1.75, GwaScale.fivePoint), 'H');
      expect(InputEncoder.encodeGwa(1.76, GwaScale.fivePoint), 'M');
      expect(InputEncoder.encodeGwa(2.50, GwaScale.fivePoint), 'M');
      expect(InputEncoder.encodeGwa(2.51, GwaScale.fivePoint), 'L');
      expect(InputEncoder.encodeGwa(3.00, GwaScale.fivePoint), 'L');
    });

    test('4.00 scale boundaries partition [2.00, 4.00]', () {
      expect(InputEncoder.encodeGwa(4.00, GwaScale.fourPoint), 'H');
      expect(InputEncoder.encodeGwa(3.25, GwaScale.fourPoint), 'H');
      expect(InputEncoder.encodeGwa(3.24, GwaScale.fourPoint), 'M');
      expect(InputEncoder.encodeGwa(2.50, GwaScale.fourPoint), 'M');
      expect(InputEncoder.encodeGwa(2.49, GwaScale.fourPoint), 'L');
      expect(InputEncoder.encodeGwa(2.00, GwaScale.fourPoint), 'L');
    });

    test('percentage scale boundaries partition [75, 100]', () {
      expect(InputEncoder.encodeGwa(100.0, GwaScale.percentage), 'H');
      expect(InputEncoder.encodeGwa(89.0, GwaScale.percentage), 'H');
      expect(InputEncoder.encodeGwa(88.9, GwaScale.percentage), 'M');
      expect(InputEncoder.encodeGwa(80.0, GwaScale.percentage), 'M');
      expect(InputEncoder.encodeGwa(79.9, GwaScale.percentage), 'L');
      expect(InputEncoder.encodeGwa(75.0, GwaScale.percentage), 'L');
    });

    test('out-of-range and non-finite values throw / return null', () {
      expect(() => InputEncoder.encodeGwa(0.99, GwaScale.fivePoint), throwsArgumentError);
      expect(() => InputEncoder.encodeGwa(3.50, GwaScale.fivePoint), throwsArgumentError);
      expect(() => InputEncoder.encodeGwa(1.99, GwaScale.fourPoint), throwsArgumentError);
      expect(() => InputEncoder.encodeGwa(4.01, GwaScale.fourPoint), throwsArgumentError);
      expect(() => InputEncoder.encodeGwa(74.9, GwaScale.percentage), throwsArgumentError);
      expect(() => InputEncoder.encodeGwa(101.0, GwaScale.percentage), throwsArgumentError);
      expect(InputEncoder.tryEncodeGwa(double.nan, GwaScale.percentage), isNull);
    });
  });

  group('InputEncoder income encoding', () {
    test('monthly income brackets match PIDS/PSA thresholds', () {
      expect(InputEncoder.encodeMonthlyIncome(0), 'I1');
      expect(InputEncoder.encodeMonthlyIncome(27745.99), 'I1');
      expect(InputEncoder.encodeMonthlyIncome(27746.0), 'I2');
      expect(InputEncoder.encodeMonthlyIncome(100000.0), 'I2');
      expect(InputEncoder.encodeMonthlyIncome(166476.0), 'I2');
      expect(InputEncoder.encodeMonthlyIncome(166476.01), 'I3');
    });

    test('annual income helper converts to monthly accurately', () {
      expect(InputEncoder.encodeAnnualIncome(250000), 'I1'); // ~20,833/mo
      expect(InputEncoder.encodeAnnualIncome(350000), 'I2'); // ~29,167/mo
      expect(InputEncoder.encodeAnnualIncome(2500000), 'I3'); // ~208,333/mo
    });

    test('rejects negative or non-finite income', () {
      expect(() => InputEncoder.encodeMonthlyIncome(-1), throwsArgumentError);
      expect(() => InputEncoder.encodeAnnualIncome(-500), throwsArgumentError);
      expect(InputEncoder.tryEncodeMonthlyIncome(double.infinity), isNull);
    });
  });

  group('InputEncoder residency, course & full profile string', () {
    test('normalizes city variants into Σ_residency', () {
      expect(InputEncoder.encodeResidency('Quezon City'), 'QC');
      expect(InputEncoder.encodeResidency('qc'), 'QC');
      expect(InputEncoder.encodeResidency('Parañaque City'), 'Paranaque');
      expect(InputEncoder.encodeResidency('Pasig City'), 'Pasig');
      expect(InputEncoder.encodeResidency('Rizal Province'), 'Rizal');
      expect(InputEncoder.encodeResidency('City of Manila'), 'Other');
    });

    test('normalizes degree program names into Σ_course', () {
      expect(InputEncoder.encodeCourse('BS Computer Science'), 'CS_IT');
      expect(InputEncoder.encodeCourse('BS Civil Engineering'), 'ENG');
      expect(InputEncoder.encodeCourse('BS Biology'), 'SCIENCE_MATH');
      expect(InputEncoder.encodeCourse('BS Accountancy'), 'BUSINESS_ACCT');
      expect(InputEncoder.encodeCourse('BSED Mathematics'), 'EDUCATION');
      expect(InputEncoder.encodeCourse('BS Agriculture'), 'AGRI');
      expect(InputEncoder.encodeCourse('AB Communication'), 'SOCSCI_COMM');
      expect(InputEncoder.encodeCourse('Doctor of Medicine'), 'OTHER');
      expect(InputEncoder.encodeCourse('CS_IT'), 'CS_IT');
    });

    test('encodeProfile produces a valid 5-symbol string w ∈ Σ^5', () {
      final w = InputEncoder.encodeProfile(
        yearLevel: 0,
        gwa: 1.50,
        gwaScale: GwaScale.fivePoint,
        monthlyIncomePhp: 20000,
        residency: 'Pasig City',
        course: 'BS Computer Science',
      );
      expect(w, ['Y0', 'H', 'I1', 'Pasig', 'CS_IT']);
      expect(InputEncoder.isValidInputString(w), isTrue);
      expect(InputEncoder.formatInputString(w), 'Y0 H I1 Pasig CS_IT');
      expect(InputEncoder.isValidInputString(['Y0', 'H', 'I1']), isFalse);
      expect(
        InputEncoder.isValidInputString(['Y0', 'Z', 'I1', 'QC', 'ENG']),
        isFalse,
      );
    });
  });

  group('ScholarshipRepository & bundled dataset integration', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    test('rejects invalid layer id, invalid symbol, duplicates, and >30 cap', () {
      final repo = ScholarshipRepository();

      expect(
        () => repo.add(const Scholarship(
          id: 'bad_layer',
          name: 'Bad Layer',
          criteria: {'unknown': {'X'}},
        )),
        throwsArgumentError,
      );

      expect(
        () => repo.add(const Scholarship(
          id: 'bad_sym',
          name: 'Bad Symbol',
          criteria: {'residency': {'Parañaque'}}, // must be 'Paranaque'
        )),
        throwsArgumentError,
      );

      repo.add(const Scholarship(id: 's1', name: 'One'));
      expect(
        () => repo.add(const Scholarship(id: 's1', name: 'Duplicate')),
        throwsArgumentError,
      );

      final tooMany = [
        for (var i = 0; i < 31; i++) Scholarship(id: 'id_$i', name: 'S$i'),
      ];
      expect(() => ScholarshipRepository(initial: tooMany), throwsStateError);
    });

    test('exportJson round-trips through loadFromJsonString', () {
      final original = ScholarshipRepository(
        initial: const [
          Scholarship(
            id: 'demo',
            name: 'Demo Grant',
            provider: 'PUP',
            criteria: {
              'year': {'Y0', 'Y1'},
              'gwa': {'H'},
            },
          ),
        ],
      );

      final reloaded = ScholarshipRepository();
      reloaded.loadFromJsonString(original.exportJson());
      expect(reloaded.scholarships.length, 1);
      expect(reloaded.findById('demo')?.criteria, {
        'year': {'Y0', 'Y1'},
        'gwa': {'H'},
      });
    });

    test('loads assets/data/scholarships.json and builds a valid MooreMachine',
        () async {
      final repo = ScholarshipRepository();
      await repo.load();

      expect(repo.isLoaded, isTrue);
      expect(repo.scholarships.length, 16);

      final machine = MooreMachine(repo.scholarships);
      expect(machine.stateCount, 406);
      expect(machine.finalStateCount, 271);
      expect(machine.transitionCount, 1035);

      // Case 1: Incoming freshman, High GWA (1.50), Low income, Pasig, CS
      final profile1 = InputEncoder.encodeProfile(
        yearLevel: 0,
        gwa: 1.50,
        gwaScale: GwaScale.fivePoint,
        monthlyIncomePhp: 20000,
        residency: 'Pasig City',
        course: 'BS Computer Science',
      );
      final matches1 = machine.output(machine.run(profile1)).map((s) => s.id);
      expect(
        matches1,
        containsAll(<String>[
          'ched_unifast_tes',
          'ched_cmsp',
          'dost_sei_undergrad',
          'gbf_stem',
          'pasig_city_scholarship',
        ]),
      );
      expect(matches1.toList(), <String>[
        'ched_unifast_tes',
        'ched_cmsp',
        'dost_sei_undergrad',
        'gbf_stem',
        'ayala_u_go',
        'clfi_nationwide',
        'owwa_edsp',
        'pasig_city_scholarship',
      ]);
      expect(matches1, isNot(contains('qc_academic')));
      expect(matches1, isNot(contains('dost_sei_jlss')));

      // Case 2: 2nd year, Average GWA (85%), Middle income, QC, Engineering
      final profile2 = InputEncoder.encodeProfile(
        yearLevel: 2,
        gwa: 85.0,
        gwaScale: GwaScale.percentage,
        monthlyIncomePhp: 50000,
        residency: 'Quezon City',
        course: 'BS Civil Engineering',
      );
      final matches2 = machine.output(machine.run(profile2)).map((s) => s.id);
      expect(matches2.toList(), <String>[
        'dost_sei_jlss',
        'gbf_stem',
        'ayala_u_go',
        'clfi_nationwide',
        'owwa_edsp',
      ]);

      // Case 3: Reaches the empty-output final state (λ(q) = ∅, no matches)
      final profileNoMatch = InputEncoder.encodeProfile(
        yearLevel: 0,
        gwa: 76.0,
        gwaScale: GwaScale.percentage,
        monthlyIncomePhp: 200000,
        residency: 'Cebu City',
        course: 'BA Fine Arts',
      );
      final finalState = machine.run(profileNoMatch);
      expect(machine.isFinal(finalState), isTrue);
      expect(machine.output(finalState), isEmpty);
    });
  });
}