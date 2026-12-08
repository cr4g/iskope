// Owner: Member B
import 'package:flutter/material.dart';

import '../machine/moore_machine.dart';
import '../models/scholarship.dart';
import 'scholarship_chip.dart';

/// Shows the Moore output λ(q) of the current state: the scholarships
/// that are still possible given the answers so far.
class StillPossibleCard extends StatelessWidget {
  const StillPossibleCard({
    super.key,
    required this.state,
    required this.scholarships,
    required this.total,
    this.onScholarshipTap,
    this.maxChips = 6,
  });

  final MooreState state;
  final List<Scholarship> scholarships;
  final int total;
  final ValueChanged<Scholarship>? onScholarshipTap;
  final int maxChips;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final shown = scholarships.take(maxChips).toList();
    final hidden = scholarships.length - shown.length;

    return Card(
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(Icons.filter_alt, color: scheme.onSecondaryContainer),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Still possible: ${scholarships.length} of $total',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: scheme.onSecondaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Tooltip(
                  message: 'Current Moore machine state (layer:mask)',
                  child: Text(
                    '$state',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontFamily: 'monospace',
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (scholarships.isEmpty)
              Text(
                'No scholarship matches these answers.',
                style: theme.textTheme.bodySmall,
              )
            else
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final s in shown)
                    ScholarshipChip(
                      scholarship: s,
                      onTap: onScholarshipTap == null
                          ? null
                          : () => onScholarshipTap!(s),
                    ),
                  if (hidden > 0)
                    Chip(
                      label: Text('+$hidden more'),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
