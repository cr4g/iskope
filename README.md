# Iskope

A Moore Machine-Based Scholarship Eligibility Matcher for College Students in Metro Manila.
COSC 302 - Automata and Language Theory, PUP Sta. Mesa.

## Setup
1. Install Flutter
2. `git clone <repo-url>`
3. `cd iskope`
4. `flutter pub get`
5. `flutter run`

## Branch rules
- `main` = stable lang. Bawal mag-push directly.
- Isang branch per feature: `feature/machine`, `feature/questionnaire`, `feature/results`, `feature/encoder-data`, `feature/admin`
- Gumawa ng Pull Request, tapos may isang magre-review bago i-merge.

## Folder ownership
| Folder | Owner |
|---|---|
| `lib/machine/`, `lib/models/`, `lib/core/symbols.dart` | A |
| `lib/screens/student/questionnaire_screen.dart`, `lib/widgets/`, `lib/screens/admin/` | B |
| `lib/screens/student/results_screen.dart`, `scholarship_details_screen.dart`, `path_trace_screen.dart` | C |
| `lib/services/`, `assets/data/` | D |