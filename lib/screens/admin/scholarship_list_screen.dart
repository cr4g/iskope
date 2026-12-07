// Owner: Member B
import 'package:flutter/material.dart';

import '../../core/symbols.dart';
import '../../machine/moore_machine.dart';
import '../../models/scholarship.dart';
import '../../services/scholarship_repository.dart';
import 'scholarship_form_screen.dart';

/// Admin: list, add, edit and delete scholarships. Also shows the size of
/// the Moore machine that the current list produces.
class ScholarshipListScreen extends StatelessWidget {
  const ScholarshipListScreen({super.key, required this.repository});

  final ScholarshipRepository repository;

  void _openForm(BuildContext context, [Scholarship? initial]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ScholarshipFormScreen(
          repository: repository,
          initial: initial,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Scholarship s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete scholarship?'),
        content: Text('"${s.name}" will be removed from this session.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) repository.remove(s.id);
  }

  String _criteriaSummary(Scholarship s) {
    final parts = <String>[
      for (final layer in kLayers)
        if ((s.criteria[layer.id] ?? const <String>{}).isNotEmpty)
          '${layer.id}: ${s.criteria[layer.id]!.join(', ')}',
    ];
    return parts.isEmpty ? 'Open to all' : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: repository,
      builder: (context, _) {
        final list = repository.scholarships;
        final full = list.length >= ScholarshipRepository.maxScholarships;
        final machine = MooreMachine(list);
        final theme = Theme.of(context);

        return Scaffold(
          appBar: AppBar(title: const Text('Scholarships')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: full ? null : () => _openForm(context),
            backgroundColor: full ? theme.disabledColor : null,
            icon: const Icon(Icons.add),
            label: const Text('Add'),
          ),
          body: Column(
            children: [
              Container(
                width: double.infinity,
                color: theme.colorScheme.secondaryContainer,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Text(
                  '${list.length}/${ScholarshipRepository.maxScholarships} '
                  'scholarships · machine: ${machine.stateCount} states, '
                  '${machine.finalStateCount} final, '
                  '${machine.transitionCount} transitions\n'
                  'Edits last until the app is closed. '
                  'Update assets/data/scholarships.json to make them permanent.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? const Center(child: Text('No scholarships yet.'))
                    : ListView.separated(
                        padding: const EdgeInsets.only(bottom: 88),
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final s = list[i];
                          return ListTile(
                            title: Text(s.name),
                            subtitle: Text(
                              [
                                if (s.provider.isNotEmpty) s.provider,
                                _criteriaSummary(s),
                              ].join('\n'),
                            ),
                            isThreeLine: s.provider.isNotEmpty,
                            onTap: () => _openForm(context, s),
                            trailing: IconButton(
                              tooltip: 'Delete',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _confirmDelete(context, s),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
