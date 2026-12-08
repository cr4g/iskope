// Owner: Member B
import 'package:flutter/material.dart';

import '../core/theme.dart';

/// One selectable answer (input symbol) for a questionnaire layer.
///
/// [remaining] is |λ(δ(q, symbol))|: how many scholarships would still be
/// possible if this answer is picked. Pass null to hide it.
class QuestionOptionTile extends StatelessWidget {
  const QuestionOptionTile({
    super.key,
    required this.label,
    required this.symbol,
    required this.selected,
    required this.onTap,
    this.hint,
    this.remaining,
  });

  final String label;
  final String symbol;
  final String? hint;
  final bool selected;
  final int? remaining;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final borderColor = selected ? scheme.primary : scheme.outlineVariant;

    return Material(
      color: selected ? scheme.primaryContainer : scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        side: BorderSide(color: borderColor, width: selected ? 2 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? scheme.primary : scheme.outline,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: theme.textTheme.titleMedium),
                    if (hint != null && hint!.isNotEmpty)
                      Text(hint!, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _SymbolBadge(symbol: symbol),
              if (remaining != null) ...[
                const SizedBox(width: 8),
                _RemainingBadge(count: remaining!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SymbolBadge extends StatelessWidget {
  const _SymbolBadge({required this.symbol});
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: 'Input symbol',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          symbol,
          style: theme.textTheme.labelSmall?.copyWith(fontFamily: 'monospace'),
        ),
      ),
    );
  }
}

class _RemainingBadge extends StatelessWidget {
  const _RemainingBadge({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final color = count > 0 ? AppTheme.eligible : AppTheme.dropped;
    return Tooltip(
      message: '$count scholarship(s) still possible with this answer',
      child: Container(
        constraints: const BoxConstraints(minWidth: 28),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          '$count',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
