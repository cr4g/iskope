import 'package:flutter/material.dart';

import '../../machine/moore_machine.dart';
import '../../models/scholarship.dart';
import 'path_trace_screen.dart';
import 'scholarship_details_screen.dart';

/// Shows the scholarships that remain eligible after the five questionnaire
/// answers have passed through the Moore machine.
class ResultsScreen extends StatelessWidget {
  const ResultsScreen({
    super.key,
    required this.eligibleScholarships,
    required this.trace,
    this.answers = const {},
    this.onStartOver,
  });

  final List<Scholarship> eligibleScholarships;
  final List<TraceStep> trace;
  final Map<String, String> answers;
  final VoidCallback? onStartOver;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hasMatches = eligibleScholarships.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scholarship Results'),
        centerTitle: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            _ResultSummary(
              count: eligibleScholarships.length,
              hasMatches: hasMatches,
            ),
            const SizedBox(height: 20),
            if (answers.isNotEmpty) ...[
              _AnswersCard(answers: answers),
              const SizedBox(height: 20),
            ],
            Row(
              children: [
                Expanded(
                  child: Text(
                    hasMatches
                        ? 'Your matching scholarships'
                        : 'No exact matches',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${eligibleScholarships.length} found',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (hasMatches)
              ...eligibleScholarships.map(
                (scholarship) => _ScholarshipResultCard(
                  scholarship: scholarship,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          ScholarshipDetailsScreen(scholarship: scholarship),
                    ),
                  ),
                ),
              )
            else
              const _NoResultsCard(),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: trace.isEmpty
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PathTraceScreen(trace: trace),
                      ),
                    ),
              icon: const Icon(Icons.route_outlined),
              label: const Text('View matching process'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
            ),
            if (onStartOver != null) ...[
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: onStartOver,
                icon: const Icon(Icons.refresh),
                label: const Text('Start over'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'Iskope provides an initial eligibility match based on the answers '
              'you entered. It does not guarantee scholarship approval. Check '
              'each provider’s official announcement for complete requirements, '
              'deadlines, and application procedures.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultSummary extends StatelessWidget {
  const _ResultSummary({required this.count, required this.hasMatches});

  final int count;
  final bool hasMatches;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            hasMatches ? Icons.verified_outlined : Icons.search_off,
            size: 30,
            color: colors.onPrimaryContainer,
          ),
          const SizedBox(height: 12),
          Text(
            hasMatches
                ? 'We found $count ${count == 1 ? 'scholarship' : 'scholarships'} for you.'
                : 'We could not find a scholarship matching every answer.',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: colors.onPrimaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasMatches
                ? 'Review the details and confirm the requirements with each provider.'
                : 'You can review your answers or check back when more scholarships are added.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: colors.onPrimaryContainer),
          ),
        ],
      ),
    );
  }
}

class _AnswersCard extends StatelessWidget {
  const _AnswersCard({required this.answers});

  final Map<String, String> answers;

  static const _labels = <String, String>{
    'year': 'Year level',
    'gwa': 'GWA',
    'income': 'Family income',
    'residency': 'Residency',
    'course': 'Course group',
  };

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your answers',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            ...answers.entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(child: Text(_labels[entry.key] ?? entry.key)),
                    const SizedBox(width: 12),
                    Text(
                      entry.value,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScholarshipResultCard extends StatelessWidget {
  const _ScholarshipResultCard({
    required this.scholarship,
    required this.onTap,
  });

  final Scholarship scholarship;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: colors.secondaryContainer,
                foregroundColor: colors.onSecondaryContainer,
                child: const Icon(Icons.school_outlined),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      scholarship.name,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (scholarship.provider.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        scholarship.provider,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoResultsCard extends StatelessWidget {
  const _NoResultsCard();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(Icons.info_outline, size: 30, color: colors.onSurfaceVariant),
          const SizedBox(height: 10),
          const Text(
            'This does not mean that you are not qualified for any scholarship. '
            'The available records may be limited, or a provider may use '
            'requirements that are not included in the current matcher.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
