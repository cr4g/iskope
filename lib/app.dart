// Owner: Member B
import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'machine/moore_machine.dart';
import 'screens/student/questionnaire_screen.dart';
import 'services/scholarship_repository.dart';
import 'widgets/explorer/automata_explorer.dart';

class IskopeApp extends StatefulWidget {
  const IskopeApp({super.key, this.repository});

  /// Injectable for tests. Defaults to one loaded from assets.
  final ScholarshipRepository? repository;

  @override
  State<IskopeApp> createState() => _IskopeAppState();
}

class _IskopeAppState extends State<IskopeApp> {
  late final ScholarshipRepository _repo =
      widget.repository ?? ScholarshipRepository();
  late final Future<void> _loading = _repo.isLoaded
      ? Future<void>.value()
      : _repo.load();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Iskope',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: FutureBuilder<void>(
        future: _loading,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (snap.hasError) {
            return Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Could not load scholarships:\n${snap.error}'),
                ),
              ),
            );
          }
          return HomeScreen(repository: _repo);
        },
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.repository});

  final ScholarshipRepository repository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ScholarshipRepository get repository => widget.repository;

  // Built once from the loaded scholarship list; shared by the
  // questionnaire and the Automata Explorer.
  late final MooreMachine _machine = MooreMachine(repository.scholarships);

  /// Symbols of the last completed questionnaire ("My answers" trace).
  List<String>? _lastAnswers;

  void _start(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuestionnaireScreen(
          machine: _machine,
          onCompleted: (symbols) => setState(() => _lastAnswers = symbols),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 24),
                          Icon(
                            Icons.school,
                            size: 72,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Iskope',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.displaySmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Answer 5 questions to find the scholarships '
                            'you are eligible for in Metro Manila.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyLarge,
                          ),
                          const SizedBox(height: 8),
                          ListenableBuilder(
                            listenable: repository,
                            builder: (context, _) => Text(
                              '${repository.scholarships.length} scholarships loaded',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                          const SizedBox(height: 32),
                          FilledButton.icon(
                            onPressed: () => _start(context),
                            icon: const Icon(Icons.play_arrow),
                            label: const Text('Start questionnaire'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                  AutomataExplorer(machine: _machine, myAnswers: _lastAnswers),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
