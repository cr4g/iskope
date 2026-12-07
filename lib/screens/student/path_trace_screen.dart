// Owner: Member C
//
// INTEGRATION PLACEHOLDER written by Member B. Member C: redesign freely,
// but keep the constructor
// PathTraceScreen({required MooreMachine machine, required List<String> answers})
// which results_screen.dart calls.
import 'package:flutter/material.dart';

import '../../machine/moore_machine.dart';

class PathTraceScreen extends StatelessWidget {
  const PathTraceScreen({
    super.key,
    required this.machine,
    required this.answers,
  });

  final MooreMachine machine;
  final List<String> answers;

  @override
  Widget build(BuildContext context) {
    final steps = machine.trace(answers);
    return Scaffold(
      appBar: AppBar(title: const Text('Path trace')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            leading: const Icon(Icons.play_arrow),
            title: Text('Start: ${machine.q0}'),
            subtitle: Text(
              'λ = ${machine.output(machine.q0).length} scholarships',
            ),
          ),
          for (final st in steps)
            ListTile(
              leading: const Icon(Icons.arrow_downward),
              title: Text('δ(${st.from}, ${st.symbol}) = ${st.to}'),
              subtitle: Text(
                '${st.layerId} · λ = '
                '${st.output.map((s) => s.name).join(', ')}',
              ),
            ),
        ],
      ),
    );
  }
}
