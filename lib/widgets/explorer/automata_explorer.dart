import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../machine/moore_machine.dart';
import '../../services/input_encoder.dart';
import 'delta_table.dart';
import 'explorer_model.dart';

enum TraceScope { sample, mine, custom }

/// Shown above the trace and transition tables.
const kTableCaption =
    'From state + answer → next state. '
    'The scholarships inside the state are the output.';

/// Interactive view of the Moore machine as transition tables: the trace of
/// one run, and the whole δ. Read-only: it never changes the machine.
class AutomataExplorer extends StatefulWidget {
  const AutomataExplorer({super.key, required this.machine, this.myAnswers});

  final MooreMachine machine;

  /// Symbols of the last completed questionnaire, if any.
  final List<String>? myAnswers;

  static const samples = <List<String>>[
    ['Y0', 'H', 'I1', 'QC', 'CS_IT'],
    ['Y2', 'M', 'I2', 'Taguig', 'ENG'],
    ['Y0', 'L', 'I3', 'Other', 'OTHER'],
  ];

  /// Width at which panels sit side by side.
  static const wideBreakpoint = 1000.0;

  @override
  State<AutomataExplorer> createState() => _AutomataExplorerState();
}

class _AutomataExplorerState extends State<AutomataExplorer> {
  static const _playInterval = Duration(milliseconds: 800);

  late ExplorerModel _model = ExplorerModel(widget.machine);

  TraceScope _scope = TraceScope.sample;
  int _sample = 0;

  /// Answers built with "what if" (tapping another answer).
  List<String>? _custom;
  late List<TraceStep> _steps = _computeSteps();
  int _step = 0;
  Timer? _timer;

  /// Question shown in the δ table; follows the trace.
  int _tableQuestion = 1;
  MooreState? _selected;

  MooreMachine get _m => widget.machine;
  MooreState get _current => _step == 0 ? _m.q0 : _steps[_step - 1].to;

  List<String> get _input => switch (_scope) {
    TraceScope.mine when widget.myAnswers != null => widget.myAnswers!,
    TraceScope.custom when _custom != null => _custom!,
    _ => AutomataExplorer.samples[_sample],
  };

  List<TraceStep> _computeSteps() => _m.trace(_input);

  List<DeltaRow> get _traceRows => [
    for (final t in _steps) _model.row(t.from, t.symbol),
  ];

  @override
  void didUpdateWidget(AutomataExplorer old) {
    super.didUpdateWidget(old);
    if (old.machine != widget.machine) {
      _model = ExplorerModel(widget.machine);
      _selected = null;
      _custom = null;
      if (_scope == TraceScope.custom) _scope = TraceScope.sample;
      _loadTrace();
    } else if (!listEquals(old.myAnswers, widget.myAnswers) &&
        _scope == TraceScope.mine) {
      _loadTrace();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ---------------------------------------------------------------- trace

  /// Moves to [step]; the δ table follows to the question just answered.
  void _goTo(int step) {
    _step = step;
    _tableQuestion = math.max(1, step);
  }

  void _loadTrace() {
    _stop();
    _steps = _computeSteps();
    _goTo(0);
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  void _next() {
    if (_step < _steps.length) setState(() => _goTo(_step + 1));
  }

  void _previous() {
    if (_step > 0) setState(() => _goTo(_step - 1));
  }

  void _reset() => setState(() {
    _stop();
    _goTo(0);
  });

  void _togglePlay() {
    if (_timer != null) {
      setState(_stop);
      return;
    }
    setState(() {
      if (_step >= _steps.length) _goTo(0);
      _timer = Timer.periodic(_playInterval, (_) {
        if (!mounted) return;
        setState(() {
          if (_step < _steps.length) _goTo(_step + 1);
          if (_step >= _steps.length) _stop();
        });
      });
    });
  }

  void _select(MooreState? s) => setState(() => _selected = s);

  void _toggleSelect(MooreState s) => _select(s == _selected ? null : s);

  /// "What if": replace the answer at [layerIndex] with [symbol], keep the
  /// other answers, and take that step.
  void _tryAnswer(int layerIndex, String symbol) => setState(() {
    _stop();
    final input = List<String>.of(_input);
    input[layerIndex] = symbol;
    _custom = input;
    _scope = TraceScope.custom;
    _steps = _computeSteps();
    _goTo(layerIndex + 1);
  });

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= AutomataExplorer.wideBreakpoint;
        final delta = _deltaPanel(context);
        final details = _detailsPanel(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _IntroCard(model: _model),
            const SizedBox(height: 16),
            _tracePanel(context, wide),
            const SizedBox(height: 16),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: delta),
                  const SizedBox(width: 16),
                  Expanded(flex: 2, child: details),
                ],
              )
            else ...[
              delta,
              const SizedBox(height: 16),
              details,
            ],
          ],
        );
      },
    );
  }

  Widget _caption(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.gold.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        kTableCaption,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _tracePanel(BuildContext context, bool wide) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasMine = widget.myAnswers != null;
    final playing = _timer != null;
    final cur = _current;

    final controls = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Trace scope',
          style: theme.textTheme.labelMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        DropdownButton<TraceScope>(
          key: const Key('trace-scope'),
          isExpanded: true,
          value: _scope,
          items: [
            const DropdownMenuItem(
              value: TraceScope.sample,
              child: Text('Sample profile', overflow: TextOverflow.ellipsis),
            ),
            DropdownMenuItem(
              value: TraceScope.mine,
              enabled: hasMine,
              child: Text(
                hasMine
                    ? 'My answers'
                    : 'My answers (finish the questionnaire)',
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (_custom != null)
              DropdownMenuItem(
                value: TraceScope.custom,
                child: Text(
                  'What if: ${_custom!.join(', ')}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (v) => setState(() {
            if (v == null) return;
            _scope = v;
            _loadTrace();
          }),
        ),
        if (_scope == TraceScope.sample)
          DropdownButton<int>(
            key: const Key('trace-sample'),
            isExpanded: true,
            value: _sample,
            items: [
              for (var i = 0; i < AutomataExplorer.samples.length; i++)
                DropdownMenuItem(
                  value: i,
                  child: Text(
                    AutomataExplorer.samples[i].join(', '),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'monospace'),
                  ),
                ),
            ],
            onChanged: (v) => setState(() {
              if (v == null) return;
              _sample = v;
              _loadTrace();
            }),
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(
              key: const Key('trace-previous'),
              onPressed: _step > 0 ? _previous : null,
              child: const Text('Previous'),
            ),
            FilledButton.tonalIcon(
              key: const Key('trace-play'),
              onPressed: _togglePlay,
              icon: Icon(playing ? Icons.pause : Icons.play_arrow),
              label: Text(playing ? 'Pause' : 'Play'),
            ),
            OutlinedButton(
              key: const Key('trace-next'),
              onPressed: _step < _steps.length ? _next : null,
              child: const Text('Next'),
            ),
            OutlinedButton(
              key: const Key('trace-reset'),
              onPressed: _reset,
              child: const Text('Reset'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Step $_step of ${_steps.length} · state ${_model.name(cur)} · '
          'layer ${cur.layer}',
          key: const Key('trace-status'),
          style: theme.textTheme.bodySmall?.copyWith(
            fontFamily: 'monospace',
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );

    final side = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _OutputBox(model: _model, state: cur, onSelect: _toggleSelect),
        const SizedBox(height: 12),
        _ChoicesBox(
          model: _model,
          from: cur,
          plannedSymbol: _step < _steps.length ? _steps[_step].symbol : null,
          onTryAnswer: _tryAnswer,
          onSelect: _toggleSelect,
        ),
      ],
    );

    final table = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Trace steps',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        _TraceTable(
          model: _model,
          rows: _traceRows,
          step: _step,
          selected: _selected,
          onSelect: _toggleSelect,
          onJump: (s) => setState(() {
            _stop();
            _goTo(s);
          }),
        ),
      ],
    );

    return _Panel(
      children: [
        Text(
          'Moore Trace',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        _caption(context),
        const SizedBox(height: 16),
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [controls, const SizedBox(height: 16), table],
                ),
              ),
              const SizedBox(width: 24),
              Expanded(flex: 2, child: side),
            ],
          )
        else ...[
          controls,
          const SizedBox(height: 16),
          table,
          const SizedBox(height: 16),
          side,
        ],
      ],
    );
  }

  Widget _deltaPanel(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final path = _traceRows;
    return _Panel(
      children: [
        Text(
          'Transition table δ (the whole machine)',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${groupDigits(_model.states.length)} states · '
          '${groupDigits(_model.transitionCount)} transitions · '
          '${groupDigits(_m.finalStateCount)} final',
          key: const Key('delta-stats'),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        _caption(context),
        const SizedBox(height: 12),
        DeltaTable(
          model: _model,
          question: _tableQuestion,
          onQuestionChanged: (q) => setState(() => _tableQuestion = q),
          pathRows: path.toSet(),
          currentRow: _step == 0 ? null : path[_step - 1],
          selected: _selected,
          onSelect: _toggleSelect,
        ),
      ],
    );
  }

  Widget _detailsPanel(BuildContext context) {
    final theme = Theme.of(context);
    final sel = _selected;
    return _Panel(
      children: [
        Text(
          'State details',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        if (sel == null)
          Text(
            'Tap a state name (like q1.3) in either table to see the '
            'scholarships inside it and where each answer leads.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          )
        else
          _StateDetails(
            model: _model,
            state: sel,
            onClose: () => _select(null),
            onSelect: _select,
          ),
      ],
    );
  }
}

// ------------------------------------------------------------------ trace

class _TraceTable extends StatelessWidget {
  const _TraceTable({
    required this.model,
    required this.rows,
    required this.step,
    required this.selected,
    required this.onSelect,
    required this.onJump,
  });

  final ExplorerModel model;
  final List<DeltaRow> rows;
  final int step;
  final MooreState? selected;
  final ValueChanged<MooreState> onSelect;
  final ValueChanged<int> onJump;

  static const _minWidth = 620.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    const mono = TextStyle(fontFamily: 'monospace', fontSize: 12);
    final header = theme.textTheme.labelMedium?.copyWith(
      color: colors.onSurfaceVariant,
      fontWeight: FontWeight.w700,
    );

    Widget pad(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: child,
    );

    Widget stateLink(MooreState s, Key key) => InkWell(
      onTap: () => onSelect(s),
      child: pad(
        Text(
          model.nameWithLeft(s),
          key: key,
          style: mono.copyWith(
            fontWeight: FontWeight.w700,
            decoration: TextDecoration.underline,
            color: s == selected ? colors.tertiary : null,
          ),
        ),
      ),
    );

    final table = Table(
      columnWidths: const {
        0: IntrinsicColumnWidth(),
        1: IntrinsicColumnWidth(),
        2: IntrinsicColumnWidth(),
        3: IntrinsicColumnWidth(),
        4: FlexColumnWidth(),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: BoxDecoration(color: colors.surfaceContainerHighest),
          children: [
            for (final h in [
              'Step',
              'From (left)',
              'Input',
              'To (left)',
              'Removed',
            ])
              pad(Text(h, style: header)),
          ],
        ),
        for (var i = 0; i < rows.length; i++)
          TableRow(
            decoration: BoxDecoration(
              color: i == step - 1
                  ? colors.primaryContainer
                  : i < step
                  ? AppTheme.gold.withValues(alpha: 0.15)
                  : null,
              border: Border(top: BorderSide(color: colors.outlineVariant)),
            ),
            children: [
              InkWell(
                onTap: () => onJump(i + 1),
                child: pad(Text('${i + 1}', style: mono)),
              ),
              stateLink(rows[i].from, Key('trace-from-$i')),
              pad(
                Text(
                  '${model.machine.layers[i].id} = ${rows[i].symbol}',
                  key: Key('trace-input-$i'),
                  style: mono,
                ),
              ),
              stateLink(rows[i].to, Key('trace-to-$i')),
              pad(
                Text(
                  rows[i].removed.isEmpty
                      ? 'none'
                      : rows[i].removed.map((s) => s.name).join(', '),
                  key: Key('trace-removed-$i'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: rows[i].removed.isEmpty
                        ? colors.onSurfaceVariant
                        : colors.error,
                  ),
                ),
              ),
            ],
          ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.max(constraints.maxWidth, _minWidth);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (constraints.maxWidth < _minWidth) const SwipeHint(),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: colors.outlineVariant),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(width: width, child: table),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// λ of the current state: the scholarships inside it.
class _OutputBox extends StatelessWidget {
  const _OutputBox({
    required this.model,
    required this.state,
    required this.onSelect,
  });

  final ExplorerModel model;
  final MooreState state;
  final ValueChanged<MooreState> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final out = model.machine.output(state);
    final isFinal = model.machine.isFinal(state);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isFinal
            ? AppTheme.eligible.withValues(alpha: 0.08)
            : colors.surfaceContainerLow,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                isFinal ? 'Final output, inside' : 'Output λ, inside',
                style: theme.textTheme.labelLarge,
              ),
              InkWell(
                onTap: () => onSelect(state),
                child: Text(
                  model.name(state),
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
              Text('·', style: theme.textTheme.labelLarge),
              Text(
                '${out.length}',
                key: const Key('trace-output-count'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                out.length == 1 ? 'scholarship' : 'scholarships',
                style: theme.textTheme.labelLarge,
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (out.isEmpty)
            Text('No scholarships left.', style: TextStyle(color: colors.error))
          else
            _NameList(
              key: const Key('trace-output-names'),
              names: [for (final s in out) s.name],
              color: AppTheme.eligible,
            ),
        ],
      ),
    );
  }
}

/// Every answer possible from [from]: symbol -> next state (left).
class _ChoicesBox extends StatelessWidget {
  const _ChoicesBox({
    required this.model,
    required this.from,
    required this.plannedSymbol,
    required this.onTryAnswer,
    required this.onSelect,
  });

  final ExplorerModel model;
  final MooreState from;
  final String? plannedSymbol;
  final void Function(int layerIndex, String symbol) onTryAnswer;
  final ValueChanged<MooreState> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final m = model.machine;
    final rows = model.rowsFrom(from);

    if (rows.isEmpty) {
      return Text(
        '${model.name(from)} is a final state: there are no more questions.',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: colors.onSurfaceVariant,
        ),
      );
    }

    final layer = m.layers[from.layer];
    final byTarget = <MooreState, List<String>>{};
    for (final r in rows) {
      byTarget.putIfAbsent(r.to, () => []).add(r.symbol);
    }
    final merged = byTarget.entries.where((e) => e.value.length > 1).toList();

    return Container(
      key: const Key('trace-choices'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'From ${model.name(from)}, answers to ${layer.question}',
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 2),
          Text(
            'Tap an answer to try it.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  SizedBox(
                    width: 132,
                    child: Tooltip(
                      message: InputEncoder.label(layer.id, r.symbol),
                      child: ActionChip(
                        key: Key('try-${from.layer}-${r.symbol}'),
                        visualDensity: VisualDensity.compact,
                        backgroundColor: r.symbol == plannedSymbol
                            ? AppTheme.gold.withValues(alpha: 0.35)
                            : null,
                        label: Text(
                          r.symbol,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onPressed: () => onTryAnswer(from.layer, r.symbol),
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward,
                    size: 16,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: InkWell(
                      onTap: () => onSelect(r.to),
                      child: Text(
                        model.nameWithLeft(r.to),
                        key: Key('choice-${from.layer}-${r.symbol}'),
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (merged.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final e in merged)
              Text(
                '${e.value.join(' and ')} both go to ${model.name(e.key)}: '
                'they leave the same scholarships, so the machine merges '
                'them into one state.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ pieces

class _Panel extends StatelessWidget {
  const _Panel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

class _NameList extends StatelessWidget {
  const _NameList({super.key, required this.names, required this.color});

  final List<String> names;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final n in names)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6, right: 6),
                  child: Icon(Icons.circle, size: 6, color: color),
                ),
                Expanded(child: Text(n)),
              ],
            ),
          ),
      ],
    );
  }
}

class _StateDetails extends StatelessWidget {
  const _StateDetails({
    required this.model,
    required this.state,
    required this.onClose,
    required this.onSelect,
  });

  final ExplorerModel model;
  final MooreState state;
  final VoidCallback onClose;
  final ValueChanged<MooreState> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final m = model.machine;
    final out = m.output(state);
    final rows = model.rowsFrom(state);
    final n = model.bitCount;
    final kind = state.layer == 0
        ? 'start state, before any question'
        : m.isFinal(state)
        ? 'final state, after all ${m.layers.length} questions'
        : 'after ${m.layers[state.layer - 1].question}';

    return Column(
      key: const Key('state-details'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                model.name(state),
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Close',
              onPressed: onClose,
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        Text('Layer ${state.layer}: $kind', style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
        Text(
          'Output λ(${model.name(state)}): ${out.length} scholarship'
          '${out.length == 1 ? '' : 's'} inside',
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: 4),
        if (out.isEmpty)
          Text('None', style: TextStyle(color: colors.error))
        else
          _NameList(
            names: [for (final s in out) s.name],
            color: AppTheme.eligible,
          ),
        const SizedBox(height: 12),
        Text(
          'Mask ($n bits, bit ${n - 1} on the left)',
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 2,
          runSpacing: 2,
          children: [
            for (var i = n - 1; i >= 0; i--)
              _BitBox(index: i, on: ((state.mask >> i) & 1) == 1),
          ],
        ),
        const SizedBox(height: 8),
        _BitLegend(model: model, mask: state.mask),
        const SizedBox(height: 12),
        Text(
          'Outgoing rows (${rows.length})',
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: 6),
        if (rows.isEmpty)
          const Text('None: this is a final state.')
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final r in rows)
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(
                    '${r.symbol} → ${model.nameWithLeft(r.to)}',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                  onPressed: () => onSelect(r.to),
                ),
            ],
          ),
      ],
    );
  }
}

class _BitBox extends StatelessWidget {
  const _BitBox({required this.index, required this.on});

  final int index;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: 'bit $index',
      child: Container(
        width: 24,
        padding: const EdgeInsets.symmetric(vertical: 2),
        decoration: BoxDecoration(
          color: on
              ? AppTheme.eligible.withValues(alpha: 0.15)
              : colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          children: [
            Text(
              '$index',
              style: TextStyle(fontSize: 8, color: colors.onSurfaceVariant),
            ),
            Text(
              on ? '1' : '0',
              style: const TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bit index -> scholarship. With [mask], marks which bits are set.
class _BitLegend extends StatelessWidget {
  const _BitLegend({required this.model, this.mask});

  final ExplorerModel model;
  final int? mask;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final list = model.machine.scholarships;
    return Wrap(
      spacing: 16,
      runSpacing: 2,
      children: [
        for (var i = 0; i < list.length; i++)
          SizedBox(
            width: 280,
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    'b$i',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
                if (mask != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Icon(
                      ((mask! >> i) & 1) == 1 ? Icons.check : Icons.close,
                      size: 14,
                      color: ((mask! >> i) & 1) == 1
                          ? AppTheme.eligible
                          : colors.outline,
                    ),
                  ),
                Expanded(
                  child: Text(
                    list[i].name,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _IntroCard extends StatelessWidget {
  const _IntroCard({required this.model});

  final ExplorerModel model;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return _Panel(
      children: [
        Text(
          'Automata Explorer',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'See how five answers move through the Moore machine behind Iskope.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Each state holds the scholarships that are still possible. '
          'States are named by layer and build order: q0 is the start, '
          'q1.0 to q1.3 are the states after Q1, and so on. Different answers '
          'that leave the same scholarships go to the same state, so the '
          'machine stays small.',
          style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
        ),
        const SizedBox(height: 8),
        const Divider(height: 1),
        Theme(
          data: theme.copyWith(dividerColor: Colors.transparent),
          child: Column(
            children: [
              ExpansionTile(
                key: const Key('section-symbols'),
                tilePadding: EdgeInsets.zero,
                title: const Text('Symbols and scholarships'),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                childrenPadding: const EdgeInsets.only(bottom: 12),
                children: [_SymbolsSection(model: model)],
              ),
              const Divider(height: 1),
              ExpansionTile(
                key: const Key('section-stats'),
                tilePadding: EdgeInsets.zero,
                title: const Text('Construction statistics'),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                childrenPadding: const EdgeInsets.only(bottom: 12),
                children: [_StatsSection(model: model)],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SymbolsSection extends StatelessWidget {
  const _SymbolsSection({required this.model});

  final ExplorerModel model;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final layers = model.machine.layers;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < layers.length; i++) ...[
          Text(
            'Σ${i + 1} (${layers[i].id}): ${layers[i].question}',
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final sym in layers[i].alphabet)
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(
                    '$sym · ${InputEncoder.label(layers[i].id, sym)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
        ],
        Text(
          'Mask bits (bit i = scholarship i)',
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: 4),
        _BitLegend(model: model),
      ],
    );
  }
}

class _StatsSection extends StatelessWidget {
  const _StatsSection({required this.model});

  final ExplorerModel model;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final m = model.machine;
    final tree = model.unmergedPerLayer;
    final merged = [for (final l in model.byLayer) l.length];
    final total = model.states.length;
    final treeTotal = model.unmergedTotal;
    final saved = treeTotal == 0 ? 0 : 100 * (treeTotal - total) / treeTotal;

    Widget cell(String text, {bool bold = false, bool right = false}) =>
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: Text(
            text,
            textAlign: right ? TextAlign.right : TextAlign.left,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w700 : FontWeight.normal,
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Table(
            key: const Key('stats-table'),
            columnWidths: const {
              0: FlexColumnWidth(3),
              1: FlexColumnWidth(2),
              2: FlexColumnWidth(2),
            },
            border: TableBorder(
              horizontalInside: BorderSide(color: colors.outlineVariant),
            ),
            children: [
              TableRow(
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                ),
                children: [
                  cell('Layer', bold: true),
                  cell('Unmerged tree', bold: true, right: true),
                  cell('Merged machine', bold: true, right: true),
                ],
              ),
              for (var l = 0; l < merged.length; l++)
                TableRow(
                  children: [
                    cell(l == 0 ? 'L0 (start)' : 'L$l (${m.layers[l - 1].id})'),
                    cell(groupDigits(tree[l]), right: true),
                    cell(groupDigits(merged[l]), right: true),
                  ],
                ),
              TableRow(
                children: [
                  cell('Total states', bold: true),
                  cell(groupDigits(treeTotal), bold: true, right: true),
                  cell(groupDigits(total), bold: true, right: true),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text('Final states: ${groupDigits(m.finalStateCount)}'),
        Text('Transitions: ${groupDigits(m.transitionCount)}'),
        Text(
          'Merging equal states turns a ${groupDigits(treeTotal)}-node '
          'decision tree into ${groupDigits(total)} states '
          '(${saved.toStringAsFixed(1)}% fewer).',
        ),
      ],
    );
  }
}
