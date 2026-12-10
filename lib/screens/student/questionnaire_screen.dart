// Owner: Member B
import 'package:flutter/material.dart';

import '../../core/symbols.dart';
import '../../machine/moore_machine.dart';
import '../../services/input_encoder.dart';
import '../../widgets/question_option_tile.dart';
import '../../widgets/still_possible_card.dart';
import 'results_screen.dart';
import 'scholarship_details_screen.dart';

/// Q1–Q5. Each answer is one input symbol fed to the Moore machine.
/// After every answer the "still possible" card shows λ of the new state.
class QuestionnaireScreen extends StatefulWidget {
  const QuestionnaireScreen({
    super.key,
    required this.machine,
    this.onCompleted,
  });

  final MooreMachine machine;

  /// Called with the 5 input symbols when the student reaches the results.
  final ValueChanged<List<String>>? onCompleted;

  @override
  State<QuestionnaireScreen> createState() => _QuestionnaireScreenState();
}

class _QuestionnaireScreenState extends State<QuestionnaireScreen> {
  late final List<String?> _answers = List<String?>.filled(
    widget.machine.layers.length,
    null,
  );
  int _index = 0;

  MooreMachine get _m => widget.machine;
  List<Layer> get _layers => _m.layers;
  Layer get _layer => _layers[_index];
  bool get _isLast => _index == _layers.length - 1;

  /// State after answering questions 0.._index-1.
  MooreState get _before =>
      _m.run([for (var i = 0; i < _index; i++) _answers[i]!]);

  /// State shown in the card: includes the current selection if any.
  MooreState get _live {
    final sel = _answers[_index];
    final before = _before;
    return sel == null ? before : _m.step(before, sel);
  }

  void _select(String symbol) => setState(() => _answers[_index] = symbol);

  void _back() {
    if (_index > 0) setState(() => _index--);
  }

  void _next() {
    if (_answers[_index] == null) return;
    if (_isLast) {
      final symbols = _answers.cast<String>().toList(growable: false);
      final trace = _m.trace(symbols); // List<TraceStep>
      final eligible = trace.last.output; // λ ng final state
      widget.onCompleted?.call(symbols);

      // layer id -> readable label, para sa "Your answers" card
      final answers = <String, String>{
        for (var i = 0; i < _layers.length; i++)
          _layers[i].id: InputEncoder.label(_layers[i].id, symbols[i]),
      };

      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ResultsScreen(
            eligibleScholarships: eligible,
            trace: trace,
            answers: answers,
            onStartOver: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
          ),
        ),
      );
    } else {
      setState(() => _index++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final before = _before;
    final live = _live;
    final selected = _answers[_index];

    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Question ${_index + 1} of ${_layers.length}'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(4),
            child: LinearProgressIndicator(
              value: (_index + (selected == null ? 0 : 1)) / _layers.length,
              backgroundColor: Colors.white24,
              valueColor: AlwaysStoppedAnimation<Color>(
                theme.colorScheme.secondary,
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Text(
                          _layer.question,
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          InputEncoder.prompt(_layer.id),
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                        for (final sym in _layer.alphabet) ...[
                          QuestionOptionTile(
                            label: InputEncoder.label(_layer.id, sym),
                            hint: InputEncoder.hint(_layer.id, sym),
                            symbol: sym,
                            selected: selected == sym,
                            remaining: _m.output(_m.step(before, sym)).length,
                            onTap: () => _select(sym),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        StillPossibleCard(
                          state: live,
                          scholarships: _m.output(live),
                          total: _m.scholarships.length,
                          onScholarshipTap: (s) => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ScholarshipDetailsScreen(scholarship: s),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _index == 0 ? null : _back,
                                child: const Text('Back'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton(
                                onPressed: selected == null ? null : _next,
                                child: Text(_isLast ? 'See results' : 'Next'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
