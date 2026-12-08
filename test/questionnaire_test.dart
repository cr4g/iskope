// Owner: Member B
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iskope/app.dart';
import 'package:iskope/models/scholarship.dart';
import 'package:iskope/screens/student/results_screen.dart';
import 'package:iskope/services/scholarship_repository.dart';

void main() {
  final scholarships = [
    const Scholarship(id: 'a', name: 'Alpha Grant', criteria: {
      'gwa': {'H'},
    }),
    const Scholarship(id: 'b', name: 'Beta Aid', criteria: {
      'residency': {'Pasig'},
    }),
  ];

  Future<void> pick(WidgetTester tester, String label) async {
    final finder = find.text(label);
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> next(WidgetTester tester, [String text = 'Next']) async {
    await tester.tap(find.widgetWithText(FilledButton, text));
    await tester.pumpAndSettle();
  }

  testWidgets('answering Q1–Q5 reaches results with λ of final state',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repo = ScholarshipRepository(initial: scholarships);
    await tester.pumpWidget(IskopeApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start questionnaire'));
    await tester.pumpAndSettle();
    expect(find.text('Question 1 of 5'), findsOneWidget);
    expect(find.text('Still possible: 2 of 2'), findsOneWidget);

    await pick(tester, '1st year');
    await next(tester);

    await pick(tester, 'High');
    expect(find.text('Still possible: 2 of 2'), findsOneWidget);
    await next(tester);

    await pick(tester, 'Low income');
    await next(tester);

    await pick(tester, 'Quezon City'); // drops Beta Aid
    expect(find.text('Still possible: 1 of 2'), findsOneWidget);
    await next(tester);

    await pick(tester, 'Engineering');
    await next(tester, 'See results');

    expect(find.byType(ResultsScreen), findsOneWidget);
    expect(find.text('Alpha Grant'), findsOneWidget);
    expect(find.text('Beta Aid'), findsNothing);
  });

  testWidgets('Next is disabled until an answer is picked, Back goes back',
      (tester) async {
    final repo = ScholarshipRepository(initial: scholarships);
    await tester.pumpWidget(IskopeApp(repository: repo));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start questionnaire'));
    await tester.pumpAndSettle();

    final nextBtn = find.widgetWithText(FilledButton, 'Next');
    expect(tester.widget<FilledButton>(nextBtn).onPressed, isNull);

    await pick(tester, '2nd year');
    expect(tester.widget<FilledButton>(nextBtn).onPressed, isNotNull);
    await next(tester);
    expect(find.text('Question 2 of 5'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Back'));
    await tester.pumpAndSettle();
    expect(find.text('Question 1 of 5'), findsOneWidget);
  });

  testWidgets('admin can add a scholarship after logging in', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repo = ScholarshipRepository(initial: scholarships);
    await tester.pumpWidget(IskopeApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Admin'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'wrong');
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    expect(find.text('Incorrect passcode'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'iskope-admin');
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    expect(find.text('Alpha Grant'), findsOneWidget);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Name *'),
      'Gamma Fund',
    );
    await pick(tester, 'Engineering');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(repo.scholarships.length, 3);
    final gamma = repo.scholarships.last;
    expect(gamma.id, 'gamma_fund');
    expect(gamma.criteria, {
      'course': {'ENG'},
    });
    expect(find.text('Gamma Fund'), findsOneWidget);
  });
}
