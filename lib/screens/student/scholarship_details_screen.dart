import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/scholarship.dart';
import '../../services/input_encoder.dart';

/// Displays everything Iskope knows about one scholarship.
///
/// Two collapsible bars explain *why* a scholarship matched
/// ("Eligibility criteria") and *what the student must prepare*
/// ("Requirements"). Machine symbols (Y0, H, I1, ...) are shown as readable
/// labels, with the provider's original wording underneath when available.
class ScholarshipDetailsScreen extends StatelessWidget {
  const ScholarshipDetailsScreen({super.key, required this.scholarship});

  final Scholarship scholarship;

  static const _layerOrder = <String>[
    'year',
    'gwa',
    'income',
    'residency',
    'course',
  ];

  static const _criterionLabels = <String, String>{
    'year': 'Year level',
    'gwa': 'GWA',
    'income': 'Family income',
    'residency': 'Residency',
    'course': 'Course group',
  };

  /// Layers whose symbols have a numeric range worth showing as a hint.
  static const _layersWithHints = <String>{'gwa', 'income'};

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Scholarship Details')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            _Header(scholarship: scholarship),
            if (scholarship.benefits.isNotEmpty) ...[
              const SizedBox(height: 16),
              _BenefitsCard(benefits: scholarship.benefits),
            ],
            const SizedBox(height: 16),
            _SectionBar(
              icon: Icons.rule_outlined,
              title: 'Eligibility criteria',
              subtitle: 'Why this scholarship matched your answers',
              children: [
                for (final layerId in _layerOrder)
                  _CriterionRow(
                    layerId: layerId,
                    label: _criterionLabels[layerId] ?? layerId,
                    symbols: scholarship.criteria[layerId] ?? const <String>{},
                    note: scholarship.notes[layerId],
                    showHints: _layersWithHints.contains(layerId),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _SectionBar(
              icon: Icons.assignment_outlined,
              title: 'Requirements',
              subtitle: 'What you may need to prepare',
              children: [
                if (scholarship.requirements.isEmpty)
                  Text(
                    'No specific requirements are listed yet. Please check the '
                    'official announcement.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  )
                else
                  for (final item in scholarship.requirements)
                    _RequirementItem(text: item),
              ],
            ),
            if (scholarship.link.isNotEmpty) ...[
              const SizedBox(height: 12),
              _LinkCard(link: scholarship.link),
            ],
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
                      'may still apply. Please confirm them with the '
                      'scholarship provider.',
                      style: textTheme.bodySmall?.copyWith(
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

class _Header extends StatelessWidget {
  const _Header({required this.scholarship});

  final Scholarship scholarship;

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
          if (scholarship.type.isNotEmpty) ...[
            const SizedBox(height: 12),
            Chip(
              label: Text(scholarship.type),
              visualDensity: VisualDensity.compact,
              backgroundColor: colors.surface,
              side: BorderSide.none,
            ),
          ],
        ],
      ),
    );
  }
}

class _BenefitsCard extends StatelessWidget {
  const _BenefitsCard({required this.benefits});

  final String benefits;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.payments_outlined, color: colors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Benefits',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(benefits),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A collapsible "bar": tap the header to show or hide its content.
class _SectionBar extends StatelessWidget {
  const _SectionBar({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: true,
        shape: const Border(),
        collapsedShape: const Border(),
        leading: Icon(icon, color: colors.primary),
        title: Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          subtitle,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

class _CriterionRow extends StatelessWidget {
  const _CriterionRow({
    required this.layerId,
    required this.label,
    required this.symbols,
    required this.showHints,
    this.note,
  });

  final String layerId;
  final String label;
  final Set<String> symbols;
  final bool showHints;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final values = symbols.toList()..sort();

    final hintLines = <String>[
      if (showHints)
        for (final symbol in values)
          if (InputEncoder.hint(layerId, symbol) != null)
            '${InputEncoder.label(layerId, symbol)}: '
                '${InputEncoder.hint(layerId, symbol)}',
    ];

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (values.isEmpty)
                Chip(
                  label: const Text('Any'),
                  visualDensity: VisualDensity.compact,
                  side: BorderSide(color: colors.outlineVariant),
                  backgroundColor: Colors.transparent,
                )
              else
                for (final symbol in values)
                  Chip(
                    label: Text(InputEncoder.label(layerId, symbol)),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: colors.secondaryContainer,
                    side: BorderSide.none,
                  ),
            ],
          ),
          for (final line in hintLines)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                line,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          if (note != null && note!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Provider says: $note',
                style: textTheme.bodySmall?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RequirementItem extends StatelessWidget {
  const _RequirementItem({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              Icons.check_circle_outline,
              size: 18,
              color: colors.primary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({required this.link});

  final String link;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: Icon(Icons.link, color: colors.primary),
        title: const Text('Official link'),
        subtitle: SelectableText(link),
        trailing: IconButton(
          tooltip: 'Copy link',
          icon: const Icon(Icons.copy_outlined),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: link));
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Link copied')),
            );
          },
        ),
      ),
    );
  }
}