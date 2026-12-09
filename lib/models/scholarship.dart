// Owner: Member B
import 'package:flutter/material.dart';

import '../../core/symbols.dart';
import '../../models/scholarship.dart';
import '../../services/input_encoder.dart';
import '../../services/scholarship_repository.dart';

/// Admin: create or edit one scholarship. For each layer (Q1–Q5) the admin
/// picks the accepted input symbols; picking none means "any answer".
class ScholarshipFormScreen extends StatefulWidget {
  const ScholarshipFormScreen({
    super.key,
    required this.repository,
    this.initial,
  });

  final ScholarshipRepository repository;
  final Scholarship? initial;

  @override
  State<ScholarshipFormScreen> createState() => _ScholarshipFormScreenState();
}

class _ScholarshipFormScreenState extends State<ScholarshipFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _id;
  late final TextEditingController _name;
  late final TextEditingController _provider;
  late final Map<String, Set<String>> _criteria;

  bool get _editing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final s = widget.initial;
    _id = TextEditingController(text: s?.id ?? '');
    _name = TextEditingController(text: s?.name ?? '');
    _provider = TextEditingController(text: s?.provider ?? '');
    _criteria = {
      for (final layer in kLayers)
        layer.id: {...?s?.criteria[layer.id]},
    };
  }

  @override
  void dispose() {
    _id.dispose();
    _name.dispose();
    _provider.dispose();
    super.dispose();
  }

  static String _slug(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');

  String? _validateId(String? value) {
    final id = (value ?? '').trim();
    if (id.isEmpty) return null; // generated from the name on save
    if (!RegExp(r'^[a-z0-9_]+$').hasMatch(id)) {
      return 'Use lowercase letters, digits and _ only';
    }
    final taken = widget.repository.containsId(id) &&
        (!_editing || id != widget.initial!.id);
    return taken ? 'ID already used' : null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    var id = _id.text.trim();
    if (id.isEmpty) id = _slug(_name.text);
    if (id.isEmpty || (widget.repository.containsId(id) &&
        (!_editing || id != widget.initial!.id))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a unique ID.')),
      );
      return;
    }
    final newCriteria = <String, Set<String>>{
      for (final e in _criteria.entries)
        if (e.value.isNotEmpty) e.key: Set<String>.of(e.value),
    };
    // When editing, keep the display-only details (benefits, requirements,
    // link, notes, type) that this form does not expose.
    final s = _editing
        ? widget.initial!.copyWith(
            id: id,
            name: _name.text.trim(),
            provider: _provider.text.trim(),
            criteria: newCriteria,
          )
        : Scholarship(
            id: id,
            name: _name.text.trim(),
            provider: _provider.text.trim(),
            criteria: newCriteria,
          );
    if (_editing) {
      widget.repository.update(widget.initial!.id, s);
    } else {
      widget.repository.add(s);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Edit scholarship' : 'Add scholarship'),
        actions: [
          TextButton(
            onPressed: _save,
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: const Text('Save'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Name *'),
                  textInputAction: TextInputAction.next,
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Name is required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _provider,
                  decoration: const InputDecoration(labelText: 'Provider'),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _id,
                  decoration: const InputDecoration(
                    labelText: 'ID',
                    helperText: 'Leave blank to generate from the name',
                  ),
                  validator: _validateId,
                ),
                const SizedBox(height: 24),
                Text('Eligibility criteria', style: theme.textTheme.titleMedium),
                Text(
                  'Select the answers this scholarship accepts. '
                  'Leave a question empty to accept any answer.',
                  style: theme.textTheme.bodySmall,
                ),
                for (final layer in kLayers) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          layer.question,
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                      Text(
                        _criteria[layer.id]!.isEmpty ? 'Any' : '',
                        style: theme.textTheme.labelSmall,
                      ),
                      if (_criteria[layer.id]!.isNotEmpty)
                        TextButton(
                          onPressed: () =>
                              setState(() => _criteria[layer.id]!.clear()),
                          child: const Text('Clear'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final sym in layer.alphabet)
                        FilterChip(
                          label: Text(InputEncoder.label(layer.id, sym)),
                          tooltip: sym,
                          selected: _criteria[layer.id]!.contains(sym),
                          onSelected: (on) => setState(() {
                            final set = _criteria[layer.id]!;
                            on ? set.add(sym) : set.remove(sym);
                          }),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(onPressed: _save, child: const Text('Save')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}