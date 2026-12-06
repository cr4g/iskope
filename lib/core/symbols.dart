/// One questionnaire question = one layer of the Moore machine.
class Layer {
  final String id;
  final String question;
  final List<String> alphabet; // input symbols accepted at this layer

  const Layer(this.id, this.question, this.alphabet);
}

const kLayers = <Layer>[
  Layer('year', 'Q1: Year level', ['Y0', 'Y1', 'Y2', 'Y3', 'Y4']),
  Layer('gwa', 'Q2: GWA band', ['H', 'M', 'L']),
  Layer('income', 'Q3: Monthly family income', ['I1', 'I2', 'I3']),
  Layer('residency', 'Q4: Residency', [
    'QC', 'Pasig', 'Taguig', 'Valenzuela', 'Makati',
    'Muntinlupa', 'Paranaque', 'Rizal', 'Other',
  ]),
  Layer('course', 'Q5: Course group', [
    'ENG', 'CS_IT', 'SCIENCE_MATH', 'BUSINESS_ACCT',
    'EDUCATION', 'AGRI', 'SOCSCI_COMM', 'OTHER',
  ]),
];

/// Σ = union of all layer alphabets.
Set<String> get kSigma => {for (final l in kLayers) ...l.alphabet};
