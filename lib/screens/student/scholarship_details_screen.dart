import 'package:flutter/material.dart';

import '../../models/scholarship.dart';

/// Displays the information currently stored for one scholarship.
///
/// The Scholarship model contains the name, provider, and encoded criteria.
/// It does not currently contain benefit amounts, deadlines, or application
/// links, so this screen avoids displaying details that are not in the data.
class ScholarshipDetailsScreen extends StatelessWidget {
  const ScholarshipDetailsScreen({super.key, required this.scholarship});

  final Scholarship scholarship;

  static const _criterionLabels = <String, String>{
    'year': 'Year level',
    'gwa': 'GWA',
    'income': 'Family income',
    'residency': 'Residency',
    'course': 'Course group',
  };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final criteria = scholarship.criteria.entries.toList()
      ..sort(
        (a, b) => _criterionLabels.keys
            .toList()
            .indexOf(a.key)
            .compareTo(_criterionLabels.keys.toList().indexOf(b.key)),
      );

    return Scaffold(
      appBar: AppBar(title: const Text('Scholarship Details')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.school_outlined,
                    size: 34,
                    color: colors.onPrimaryContainer,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    scholarship.name,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (scholarship.provider.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      scholarship.provider,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'Eligibility criteria used by Iskope',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'These are the encoded conditions that the Moore machine checks '
              'against your questionnaire answers.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            if (criteria.isEmpty)
              const _NoCriteriaCard()
            else
              ...criteria.map(
                (entry) => _CriterionCard(
                  label: _criterionLabels[entry.key] ?? entry.key,
                  symbols: entry.value,
                ),
              ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: colors.onSurfaceVariant),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'A match only means that the scholarship passed the '
                      'criteria currently encoded in Iskope. Other provider '
                      'requirements, documents, deadlines, and award decisions '
                      'may still apply. Please confirm them with the scholarship '
                      'provider.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CriterionCard extends StatelessWidget {
  const _CriterionCard({required this.label, required this.symbols});

  final String label;
  final Set<String> symbols;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final values = symbols.toList()..sort();

    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: values
                  .map(
                    (symbol) => Chip(
                      label: Text(symbol),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: colors.secondaryContainer,
                      side: BorderSide.none,
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoCriteriaCard extends StatelessWidget {
  const _NoCriteriaCard();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Text(
        'No specific criteria are encoded for this scholarship. '
        'In the current Moore machine, a scholarship with no criteria '
        'accepts every input symbol. Confirm that this is intentional '
        'before using it for eligibility matching.',
      ),
    );
  }
}
