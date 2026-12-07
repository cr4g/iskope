// Owner: Member C
//
// INTEGRATION PLACEHOLDER written by Member B. Member C: redesign freely,
// but keep the constructor ScholarshipDetailsScreen({required Scholarship
// scholarship}), which the questionnaire and results screens call.
import 'package:flutter/material.dart';

import '../../core/symbols.dart';
import '../../models/scholarship.dart';
import '../../services/input_encoder.dart';

class ScholarshipDetailsScreen extends StatelessWidget {
  const ScholarshipDetailsScreen({super.key, required this.scholarship});

  final Scholarship scholarship;

  @override
  Widget build(BuildContext context) {
    final s = scholarship;
    return Scaffold(
      appBar: AppBar(title: Text(s.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (s.provider.isNotEmpty)
            Text(s.provider, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          for (final layer in kLayers)
            ListTile(
              title: Text(layer.question),
              subtitle: Text(
                (s.criteria[layer.id] ?? const <String>{}).isEmpty
                    ? 'Any'
                    : s.criteria[layer.id]!
                        .map((sym) => InputEncoder.label(layer.id, sym))
                        .join(', '),
              ),
            ),
        ],
      ),
    );
  }
}
