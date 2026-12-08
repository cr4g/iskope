// Owner: Member D
import '../core/symbols.dart';

/// Supported academic grading scales converted into the finite GWA alphabet
/// Σ_gwa = {H, M, L}.
enum GwaScale {
  /// Philippine 1.00–5.00 scale (lower is better; e.g., PUP, UP).
  /// Passing range mapped to Σ_gwa: [1.00, 3.00].
  fivePoint,

  /// 4.00 GPA scale (higher is better; e.g., DLSU, ADMU).
  /// Mapped range: [2.00, 4.00].
  fourPoint,

  /// Percentage grading scale (higher is better; e.g., SHS report card).
  /// Passing range mapped to Σ_gwa: [75.0, 100.0].
  percentage,
}

/// Maps raw, continuous student inputs onto Iskope's finite input alphabet Σ
/// defined in [kLayers], and provides human-readable UI metadata for every
/// layer and input symbol.
///
/// Formally, this implements the encoding homomorphism
/// E = (E_year, E_gwa, E_income, E_residency, E_course) : U -> Σ_1 × ... × Σ_5
/// so that any valid student profile becomes a 5-symbol string w ∈ Σ^5
/// consumable by MooreMachine.
class InputEncoder {
  InputEncoder._();
  // Finalized numeric thresholds (from Section 5.2 / Master Sheet)

  /// Monthly family income upper bound (exclusive) for Low Income (I1), in PHP.
  static const double lowIncomeUpperBound = 27746.0;

  /// Monthly family income upper bound (inclusive) for Middle Income (I2), in PHP.
  static const double middleIncomeUpperBound = 166476.0;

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
      'M': 'Average',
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

  /// Finalized GWA (H/M/L) and Monthly Family Income (I1–I3) ranges shown in
  /// the questionnaire tiles so students pick the exact equivalence class.
  static const _hints = <String, Map<String, String>>{
    'gwa': {
      'H': '1.00–1.75 (5.0 scale) · 3.25–4.00 (4.0 scale) · 89–100%',
      'M': '1.76–2.50 (5.0 scale) · 2.50–3.24 (4.0 scale) · 80–88%',
      'L': '2.51–3.00 (5.0 scale) · 2.00–2.49 (4.0 scale) · 75–79%',
    },
    'income': {
      'I1': 'Below ₱27,746/month (< ₱332,952/year)',
      'I2': '₱27,746 – ₱166,476/month (₱332,952 – ₱1,997,712/year)',
      'I3': 'Above ₱166,476/month (> ₱1,997,712/year)',
    },
    'course': {
      'ENG': 'Civil, Mechanical, Electrical, Industrial, etc.',
      'CS_IT': 'Computer Science, IT, Data Science, IS',
      'SCIENCE_MATH': 'Biology, Chemistry, Physics, Math, Statistics',
      'BUSINESS_ACCT': 'Accountancy, Finance, Business Administration',
      'EDUCATION': 'BSED, BEED, STEM / Teacher Education',
      'AGRI': 'Agriculture, Forestry, Fisheries, Agribusiness',
      'SOCSCI_COMM': 'Psychology, Communication, Journalism, Political Science',
      'OTHER': 'Nursing, Medicine, Hospitality, Architecture, Arts, etc.',
    },
  };

  // UI Metadata Helpers (used by QuestionnaireScreen & ScholarshipFormScreen)

  /// Sub-heading shown under the question.
  static String prompt(String layerId) => _prompts[layerId] ?? '';

  /// Human-readable label for an input symbol. Falls back to the symbol.
  static String label(String layerId, String symbol) =>
      _labels[layerId]?[symbol] ?? symbol;

  /// Optional extra line (e.g. the finalized numeric range of a band).
  static String? hint(String layerId, String symbol) =>
      _hints[layerId]?[symbol];

  // Formal Input Encoding Functions: Raw Student Data -> Σ

  /// E_year: maps a numeric year level (0 = incoming freshman, 1..3 = 1st..3rd,
  /// 4+ = 4th year and above) into Σ_year = {Y0, Y1, Y2, Y3, Y4}.
  static String encodeYear(int yearLevel) {
    if (yearLevel < 0) {
      throw ArgumentError.value(
        yearLevel,
        'yearLevel',
        'Year level cannot be negative.',
      );
    }
    if (yearLevel == 0) return 'Y0';
    if (yearLevel == 1) return 'Y1';
    if (yearLevel == 2) return 'Y2';
    if (yearLevel == 3) return 'Y3';
    return 'Y4';
  }

  /// E_gwa: partitions a raw numeric GWA under [scale] into Σ_gwa = {H, M, L}.
  ///
  /// Intervals form a disjoint partition of the passing domain (no gaps):
  /// - [GwaScale.fivePoint]:  H = [1.00, 1.75], M = (1.75, 2.50], L = (2.50, 3.00]
  /// - [GwaScale.fourPoint]:  H = [3.25, 4.00], M = [2.50, 3.25), L = [2.00, 2.50)
  /// - [GwaScale.percentage]: H = [89.0, 100.0], M = [80.0, 89.0), L = [75.0, 80.0)
  ///
  /// Throws [ArgumentError] if [value] is NaN, infinite, or outside the
  /// valid passing range for [scale].
  static String encodeGwa(double value, GwaScale scale) {
    if (value.isNaN || value.isInfinite) {
      throw ArgumentError.value(value, 'value', 'GWA must be a finite number.');
    }

    switch (scale) {
      case GwaScale.fivePoint:
        if (value < 1.00 || value > 3.00) {
          throw ArgumentError.value(
            value,
            'value',
            '1.00–5.00 scale GWA must be between 1.00 and 3.00.',
          );
        }
        if (value <= 1.75) return 'H';
        if (value <= 2.50) return 'M';
        return 'L';

      case GwaScale.fourPoint:
        if (value < 2.00 || value > 4.00) {
          throw ArgumentError.value(
            value,
            'value',
            '4.00 scale GWA must be between 2.00 and 4.00.',
          );
        }
        if (value >= 3.25) return 'H';
        if (value >= 2.50) return 'M';
        return 'L';

      case GwaScale.percentage:
        if (value < 75.0 || value > 100.0) {
          throw ArgumentError.value(
            value,
            'value',
            'Percentage GWA must be between 75 and 100.',
          );
        }
        if (value >= 89.0) return 'H';
        if (value >= 80.0) return 'M';
        return 'L';
    }
  }

  /// Null-safe variant of [encodeGwa]; returns `null` when out of range.
  static String? tryEncodeGwa(double value, GwaScale scale) {
    try {
      return encodeGwa(value, scale);
    } on ArgumentError {
      return null;
    }
  }

  /// E_income: partitions monthly family income (PHP) into Σ_income = {I1, I2, I3}.
  /// - I1 (Low):    [0, 27,746)
  /// - I2 (Middle): [27,746, 166,476]
  /// - I3 (High):   (166,476, ∞)
  ///
  /// Throws [ArgumentError] for negative, NaN, or infinite values.
  static String encodeMonthlyIncome(double monthlyPhp) {
    if (monthlyPhp.isNaN || monthlyPhp.isInfinite || monthlyPhp < 0) {
      throw ArgumentError.value(
        monthlyPhp,
        'monthlyPhp',
        'Monthly family income must be a non-negative finite number.',
      );
    }
    if (monthlyPhp < lowIncomeUpperBound) return 'I1';
    if (monthlyPhp <= middleIncomeUpperBound) return 'I2';
    return 'I3';
  }

  /// Convenience converter for annual family income (PHP/year -> monthly -> Σ_income).
  static String encodeAnnualIncome(double annualPhp) {
    if (annualPhp.isNaN || annualPhp.isInfinite || annualPhp < 0) {
      throw ArgumentError.value(
        annualPhp,
        'annualPhp',
        'Annual family income must be a non-negative finite number.',
      );
    }
    return encodeMonthlyIncome(annualPhp / 12.0);
  }

  /// Null-safe variant of [encodeMonthlyIncome]; returns `null` if invalid.
  static String? tryEncodeMonthlyIncome(double monthlyPhp) {
    try {
      return encodeMonthlyIncome(monthlyPhp);
    } on ArgumentError {
      return null;
    }
  }

  /// E_residency: normalizes a city/province name into Σ_residency.
  /// Unrecognized cities cleanly fall back to `'Other'`.
  static String encodeResidency(String rawLocation) {
    final normalized = rawLocation
        .trim()
        .toLowerCase()
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp(r'\s+'), ' ');

    if (normalized.isEmpty) return 'Other';
    if (normalized == 'qc' || normalized.contains('quezon city')) return 'QC';
    if (normalized.contains('pasig')) return 'Pasig';
    if (normalized.contains('taguig')) return 'Taguig';
    if (normalized.contains('valenzuela')) return 'Valenzuela';
    if (normalized.contains('makati')) return 'Makati';
    if (normalized.contains('muntinlupa')) return 'Muntinlupa';
    if (normalized.contains('paranaque')) return 'Paranaque';
    if (normalized.contains('rizal')) return 'Rizal';
    return 'Other';
  }

  /// E_course: maps a degree program name or symbol into Σ_course.
  /// Unrecognized degree programs fall back to `'OTHER'`.
  static String encodeCourse(String rawCourse) {
    final trimmed = rawCourse.trim();
    if (trimmed.isEmpty) return 'OTHER';

    // Accept exact alphabet symbols directly (e.g., 'CS_IT', 'ENG').
    final upper = trimmed.toUpperCase();
    if (isValidSymbol('course', upper)) return upper;

    final lower = trimmed.toLowerCase();

    if (lower.contains('engineer')) return 'ENG';
    if (lower.contains('computer') ||
        lower.contains('information tech') ||
        lower.contains('information sys') ||
        lower.contains('data science') ||
        lower.contains('data analytics') ||
        RegExp(r'\b(cs|it|bscs|bsit|bsis)\b').hasMatch(lower)) {
      return 'CS_IT';
    }
    if (lower.contains('agri') ||
        lower.contains('forestry') ||
        lower.contains('fisheries') ||
        lower.contains('horticulture') ||
        lower.contains('animal science')) {
      return 'AGRI';
    }
    if (lower.contains('education') ||
        lower.contains('teaching') ||
        RegExp(r'\b(bsed|beed)\b').hasMatch(lower)) {
      return 'EDUCATION';
    }
    if (lower.contains('account') ||
        lower.contains('business') ||
        lower.contains('finance') ||
        lower.contains('economics') ||
        lower.contains('marketing') ||
        lower.contains('management')) {
      return 'BUSINESS_ACCT';
    }
    if (lower.contains('biology') ||
        lower.contains('chemistry') ||
        lower.contains('physics') ||
        lower.contains('math') ||
        lower.contains('statistics') ||
        lower.contains('food tech') ||
        lower.contains('applied science') ||
        lower.contains('pure science')) {
      return 'SCIENCE_MATH';
    }
    if (lower.contains('psych') ||
        lower.contains('comm') ||
        lower.contains('journalism') ||
        lower.contains('sociology') ||
        lower.contains('political')) {
      return 'SOCSCI_COMM';
    }
    return 'OTHER';
  }

  /// Encodes a complete raw student profile into an ordered 5-symbol input
  /// string w ∈ Σ_year × Σ_gwa × Σ_income × Σ_residency × Σ_course
  /// matching [kLayers] order, ready for `MooreMachine.run(w)` / `trace(w)`.
  static List<String> encodeProfile({
    required int yearLevel,
    required double gwa,
    required GwaScale gwaScale,
    required double monthlyIncomePhp,
    required String residency,
    required String course,
  }) {
    return List<String>.unmodifiable(<String>[
      encodeYear(yearLevel),
      encodeGwa(gwa, gwaScale),
      encodeMonthlyIncome(monthlyIncomePhp),
      encodeResidency(residency),
      encodeCourse(course),
    ]);
  }

  // ---------------------------------------------------------------------------
  // Formal Alphabet Validation Helpers (Σ membership checks)
  // ---------------------------------------------------------------------------

  /// Returns `true` iff [symbol] belongs to the alphabet Σ_i of [layerId].
  static bool isValidSymbol(String layerId, String symbol) {
    for (final layer in kLayers) {
      if (layer.id == layerId) {
        return layer.alphabet.contains(symbol);
      }
    }
    return false;
  }

  /// Returns `true` iff [symbols] is a well-formed input string
  /// w ∈ Σ_1 × Σ_2 × ... × Σ_n accepted by the layered Moore machine.
  static bool isValidInputString(
    List<String> symbols, {
    List<Layer> layers = kLayers,
  }) {
    if (symbols.length != layers.length) return false;
    for (var i = 0; i < layers.length; i++) {
      if (!layers[i].alphabet.contains(symbols[i])) {
        return false;
      }
    }
    return true;
  }

  /// Formats an encoded input string as space-separated symbols
  /// (e.g., `"Y0 H I1 Pasig CS_IT"`), matching formal automata notation.
  static String formatInputString(List<String> symbols) => symbols.join(' ');
}