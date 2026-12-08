// Owner: Member C
//
// INTEGRATION PLACEHOLDER written by Member B so the questionnaire has a
// place to land. Member C: redesign freely, but keep the constructor
// ResultsScreen({required MooreMachine machine, required List<String> answers})
// which questionnaire_screen.dart calls.
import 'package:flutter/material.dart';

import '../../machine/moore_machine.dart';
import 'path_trace_screen.dart';
import 'scholarship_details_screen.dart';

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({
    super.key,
    required this.machine,
    required this.answers,
  });

  final MooreMachine machine;

  /// One input symbol per layer, in order (Q1..Q5).
  final List<String> answers;

  @override
  Widget build(BuildContext context) {
    final finalState = machine.run(answers);
    final eligible = machine.output(finalState);

    return Scaffold(
      appBar: AppBar(title: const Text('Your results')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'You are eligible for ${eligible.length} of '
            '${machine.scholarships.length} scholarships.',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final s in eligible)
            ListTile(
              title: Text(s.name),
              subtitle: s.provider.isEmpty ? null : Text(s.provider),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ScholarshipDetailsScreen(scholarship: s),
                ),
              ),
            ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    PathTraceScreen(machine: machine, answers: answers),
              ),
            ),
            icon: const Icon(Icons.timeline),
            label: const Text('Show path trace'),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
            child: const Text('Start over'),
          ),
        ],
      ),
    );
  }
}
