// Owner: Member D
//
// INTEGRATION PLACEHOLDER written by Member B so the questionnaire can show
// readable answers. Member D: keep prompt(), label() and hint() (used by
// questionnaire_screen.dart and scholarship_form_screen.dart) and finalize
// the ranges marked TODO for the I1–I3 and H/M/L bands.

class InputEncoder {
  InputEncoder._();

  static const _prompts = <String, String>{
    'year': 'What year level will you be in this school year?',
    'gwa': 'What is your latest General Weighted Average (GWA)?',
    'income': 'What is your family\'s total monthly income?',
    'residency': 'Where do you live?',
    'course': 'Which group does your course belong to?',
  };

  static const _labels = <String, Map<String, String>>{
    'year': {
      'Y0': 'Incoming freshman',
      'Y1': '1st year',
      'Y2': '2nd year',
      'Y3': '3rd year',
      'Y4': '4th year or higher',
    },
    'gwa': {
      'H': 'High',
      'M': 'Middle',
      'L': 'Low',
    },
    'income': {
      'I1': 'Low income',
      'I2': 'Middle income',
      'I3': 'High income',
    },
    'residency': {
      'QC': 'Quezon City',
      'Pasig': 'Pasig',
      'Taguig': 'Taguig',
      'Valenzuela': 'Valenzuela',
      'Makati': 'Makati',
      'Muntinlupa': 'Muntinlupa',
      'Paranaque': 'Parañaque',
      'Rizal': 'Rizal province',
      'Other': 'Other / none of the above',
    },
    'course': {
      'ENG': 'Engineering',
      'CS_IT': 'Computer Science / IT',
      'SCIENCE_MATH': 'Science / Mathematics',
      'BUSINESS_ACCT': 'Business / Accountancy',
      'EDUCATION': 'Education',
      'AGRI': 'Agriculture',
      'SOCSCI_COMM': 'Social Sciences / Communication',
      'OTHER': 'Other',
    },
  };

  // TODO(Member D): replace with the final researched ranges.
  static const _hints = <String, Map<String, String>>{
    'gwa': {
      'H': 'Range TBD (Member D)',
      'M': 'Range TBD (Member D)',
      'L': 'Range TBD (Member D)',
    },
    'income': {
      'I1': 'Range TBD (Member D)',
      'I2': 'Range TBD (Member D)',
      'I3': 'Range TBD (Member D)',
    },
  };

  /// Sub-heading shown under the question.
  static String prompt(String layerId) => _prompts[layerId] ?? '';

  /// Human-readable label for an input symbol. Falls back to the symbol.
  static String label(String layerId, String symbol) =>
      _labels[layerId]?[symbol] ?? symbol;

  /// Optional extra line (e.g. the numeric range of a band).
  static String? hint(String layerId, String symbol) =>
      _hints[layerId]?[symbol];
}
