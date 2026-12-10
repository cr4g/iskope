import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../machine/moore_machine.dart';
import 'explorer_model.dart';

/// The whole transition function δ, one question (layer) at a time.
/// Rows on the current trace are highlighted. The list is virtualised
/// (Q5 alone has 736 rows).
class DeltaTable extends StatefulWidget {
  const DeltaTable({
    super.key,
    required this.model,
    required this.question,
    required this.onQuestionChanged,
    required this.pathRows,
    required this.currentRow,
    required this.selected,
    required this.onSelect,
  });

  final ExplorerModel model;

  /// 1-based question number whose rows are shown.
  final int question;
  final ValueChanged<int> onQuestionChanged;

  /// Every row the current trace uses.
  final Set<DeltaRow> pathRows;

  /// The row of the step just taken, if any.
  final DeltaRow? currentRow;

  final MooreState? selected;
  final ValueChanged<MooreState> onSelect;

  static const rowHeight = 40.0;
  static const viewportHeight = 400.0;
  static const minTableWidth = 680.0;

  @override
  State<DeltaTable> createState() => _DeltaTableState();
}

class _DeltaTableState extends State<DeltaTable> {
  final _filter = TextEditingController();
  bool _onlyPath = false;
  String _query = '';

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  bool _matches(DeltaRow r) {
    if (_onlyPath && !widget.pathRows.contains(r)) return false;
    if (_query.isEmpty) return true;
    final m = widget.model;
    final hay = [
      m.name(r.from),
      m.name(r.to),
      r.symbol,
      m.machine.layers[r.from.layer].id,
      for (final s in r.removed) s.name,
    ].join(' ').toLowerCase();
    return hay.contains(_query);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final m = widget.model;
    final all = m.rowsByQuestion[widget.question - 1];
    final rows = all.where(_matches).toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var q = 1; q <= m.rowsByQuestion.length; q++)
              ChoiceChip(
                key: Key('delta-q$q'),
                label: Text(
                  'Q$q ${m.machine.layers[q - 1].id} · '
                  '${m.rowsByQuestion[q - 1].length}',
                ),
                selected: q == widget.question,
                onSelected: (_) => widget.onQuestionChanged(q),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            InkWell(
              key: const Key('delta-only-path'),
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _onlyPath = !_onlyPath),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    value: _onlyPath,
                    onChanged: (v) => setState(() => _onlyPath = v ?? false),
                  ),
                  const Flexible(child: Text('Only rows on the current path')),
                  const SizedBox(width: 8),
                ],
              ),
            ),
            SizedBox(
              width: 280,
              child: TextField(
                key: const Key('delta-filter'),
                controller: _filter,
                decoration: const InputDecoration(
                  isDense: true,
                  prefixIcon: Icon(Icons.search, size: 20),
                  hintText: 'Filter: state, answer or scholarship',
                ),
                onChanged: (v) =>
                    setState(() => _query = v.trim().toLowerCase()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '${rows.length} of ${all.length} rows',
          key: const Key('delta-row-count'),
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = math.max(
              constraints.maxWidth,
              DeltaTable.minTableWidth,
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (constraints.maxWidth < DeltaTable.minTableWidth)
                  const SwipeHint(),
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: colors.outlineVariant),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: width,
                        child: Column(
                          children: [
                            const _HeaderRow(),
                            SizedBox(
                              height: DeltaTable.viewportHeight,
                              child: rows.isEmpty
                                  ? const Center(child: Text('No rows match.'))
                                  : ListView.builder(
                                      key: const Key('delta-list'),
                                      itemExtent: DeltaTable.rowHeight,
                                      itemCount: rows.length,
                                      itemBuilder: (context, i) =>
                                          _DeltaRowView(
                                            model: m,
                                            row: rows[i],
                                            onPath: widget.pathRows.contains(
                                              rows[i],
                                            ),
                                            current: identical(
                                              rows[i],
                                              widget.currentRow,
                                            ),
                                            selected: widget.selected,
                                            onSelect: widget.onSelect,
                                          ),
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

const _wFrom = 96.0;
const _wInput = 150.0;
const _wTo = 96.0;
const _wLeft = 52.0;

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final style = theme.textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w700,
      color: colors.onSurfaceVariant,
    );
    Widget cell(String t, double? w) {
      final c = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Text(t, style: style),
      );
      return w == null ? Expanded(child: c) : SizedBox(width: w, child: c);
    }

    return ColoredBox(
      color: colors.surfaceContainerHighest,
      child: Row(
        children: [
          cell('From', _wFrom),
          cell('Input', _wInput),
          cell('To', _wTo),
          cell('Left', _wLeft),
          cell('Removed', null),
        ],
      ),
    );
  }
}

class _DeltaRowView extends StatelessWidget {
  const _DeltaRowView({
    required this.model,
    required this.row,
    required this.onPath,
    required this.current,
    required this.selected,
    required this.onSelect,
  });

  final ExplorerModel model;
  final DeltaRow row;
  final bool onPath;
  final bool current;
  final MooreState? selected;
  final ValueChanged<MooreState> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    const mono = TextStyle(fontFamily: 'monospace', fontSize: 12);
    final bg = current
        ? colors.primaryContainer
        : onPath
        ? AppTheme.gold.withValues(alpha: 0.2)
        : (row.from == selected || row.to == selected)
        ? colors.tertiaryContainer.withValues(alpha: 0.5)
        : null;
    final removed = row.removed.map((s) => s.name).join(', ');

    Widget link(MooreState s, double w) => SizedBox(
      width: w,
      child: InkWell(
        onTap: () => onSelect(s),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              model.name(s),
              style: mono.copyWith(
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.underline,
                color: s == selected ? colors.tertiary : null,
              ),
            ),
          ),
        ),
      ),
    );

    Widget plain(Widget child, double? w) {
      final c = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Align(alignment: Alignment.centerLeft, child: child),
      );
      return w == null ? Expanded(child: c) : SizedBox(width: w, child: c);
    }

    return Container(
      decoration: BoxDecoration(
        color: bg,
        border: Border(
          bottom: BorderSide(
            color: colors.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: Row(
        children: [
          link(row.from, _wFrom),
          plain(
            Text(
              '${model.machine.layers[row.from.layer].id} = ${row.symbol}',
              style: mono,
            ),
            _wInput,
          ),
          link(row.to, _wTo),
          plain(Text('${model.left(row.to)}', style: mono), _wLeft),
          plain(
            Tooltip(
              message: removed.isEmpty ? 'Nothing removed' : removed,
              child: Text(
                removed.isEmpty ? 'none' : removed,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: removed.isEmpty
                      ? colors.onSurfaceVariant
                      : colors.error,
                ),
              ),
            ),
            null,
          ),
        ],
      ),
    );
  }
}

/// Shown above a table that is wider than the screen.
class SwipeHint extends StatelessWidget {
  const SwipeHint({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(Icons.swipe_left, size: 16, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Swipe the table sideways to see every column.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
