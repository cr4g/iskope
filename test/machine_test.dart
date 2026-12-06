import 'package:flutter_test/flutter_test.dart';
import 'package:iskope/machine/moore_machine.dart';
import 'package:iskope/models/scholarship.dart';

void main() {
  final a = Scholarship(id: 'a', name: 'A', criteria: {
    'year': {'Y0'},
    'gwa': {'H'},
    'income': {'I1'},
  });
  final b = Scholarship(id: 'b', name: 'B', criteria: {
    'gwa': {'M', 'H'},
    'residency': {'Pasig'},
  });
  final c = Scholarship(id: 'c', name: 'C'); // no criteria = open to all

  late MooreMachine m;
  setUp(() => m = MooreMachine([a, b, c]));

  List<String> ids(List<String> input) =>
      m.output(m.run(input)).map((s) => s.id).toList();

  test('q0 outputs every scholarship', () {
    expect(m.output(m.q0).map((s) => s.id), ['a', 'b', 'c']);
  });

  test('eligible in all', () {
    expect(ids(['Y0', 'H', 'I1', 'Pasig', 'ENG']), ['a', 'b', 'c']);
  });

  test('wrong year drops A', () {
    expect(ids(['Y1', 'H', 'I1', 'Pasig', 'ENG']), ['b', 'c']);
  });

  test('low GWA and high income leaves only open scholarship', () {
    expect(ids(['Y0', 'L', 'I3', 'QC', 'ENG']), ['c']);
  });

  test('equivalent inputs merge into the same state (Moore)', () {
    final s1 = m.run(['Y0', 'H', 'I1', 'QC', 'ENG']);
    final s2 = m.run(['Y0', 'H', 'I1', 'Other', 'ENG']);
    expect(s1, s2);
  });

  test('trace has one step per question and ends at run() state', () {
    final input = ['Y0', 'H', 'I1', 'Pasig', 'ENG'];
    final steps = m.trace(input);
    expect(steps.length, 5);
    expect(steps.last.to, m.run(input));
    expect(m.isFinal(steps.last.to), true);
  });

  test('invalid symbol throws', () {
    expect(() => m.run(['Y9']), throwsArgumentError);
  });
}