import '../models/demographic_profile.dart';
import '../models/health_record.dart';
import 'clinical_unit_converter.dart';
import 'loinc_dictionary.dart';

/// Represents a standardized demographic reference range benchmark derived
/// from international clinical consensus recommendations (e.g. IFCC, AACC/ADLM, CDC, WHO).
class DemographicReferenceRange {
  const DemographicReferenceRange({
    this.lowerBound,
    this.upperBound,
    required this.unit,
    required this.standardSource,
    required this.stratification,
  });

  /// The inclusive lower reference limit, or null if open-ended (e.g. `< 100 mg/dL`).
  final double? lowerBound;

  /// The inclusive upper reference limit, or null if open-ended (e.g. `>= 40 mg/dL`).
  final double? upperBound;

  /// The canonical clinical measurement unit for these bounds (e.g. `'mg/dL'`).
  final String unit;

  /// The consensus standard or guideline authority (e.g. `'IFCC'`, `'AACC / ADLM'`, `'CDC'`).
  final String standardSource;

  /// Descriptive demographic strata (e.g. `'Adult Male'`, `'Adult Female'`, `'Adult (all sexes)'`).
  final String stratification;

  /// Evaluates whether a numeric value is within, above, or below this consensus baseline.
  HealthReferenceStatus evaluate(double value) {
    if (upperBound != null && value > upperBound!) {
      return HealthReferenceStatus.above;
    }
    if (lowerBound != null && value < lowerBound!) {
      return HealthReferenceStatus.below;
    }
    if (lowerBound != null || upperBound != null) {
      return HealthReferenceStatus.within;
    }
    return HealthReferenceStatus.unspecified;
  }

  /// Formats the range bounds for display (e.g. `'70 – 99 mg/dL'`, `'< 100 mg/dL'`, `'>= 40 mg/dL'`).
  String formatRange() {
    if (lowerBound != null && upperBound != null) {
      return '${formatSensibleNumber(lowerBound!)} – ${formatSensibleNumber(upperBound!)} $unit';
    }
    if (lowerBound != null && upperBound == null) {
      return '>= ${formatSensibleNumber(lowerBound!)} $unit';
    }
    if (lowerBound == null && upperBound != null) {
      return '< ${formatSensibleNumber(upperBound!)} $unit';
    }
    return 'Unspecified';
  }

  /// Converts this demographic range into a [targetUnit] using [ClinicalUnitConverter] if compatible.
  DemographicReferenceRange? convertToUnit(
    String targetUnit, {
    String? code,
    String? name,
  }) {
    if (unit.trim().toLowerCase() == targetUnit.trim().toLowerCase()) {
      return this;
    }
    final conv = ClinicalUnitConverter.findConversion(
      code: code,
      name: name,
      unit: unit,
    );
    if (conv == null || !conv.isCompatibleUnit(targetUnit)) {
      return null;
    }
    final newLower = lowerBound != null
        ? conv.convert(lowerBound!, fromUnit: unit, toUnit: targetUnit)
        : null;
    final newUpper = upperBound != null
        ? conv.convert(upperBound!, fromUnit: unit, toUnit: targetUnit)
        : null;

    return DemographicReferenceRange(
      lowerBound: newLower,
      upperBound: newUpper,
      unit: targetUnit,
      standardSource: standardSource,
      stratification: stratification,
    );
  }
}

/// A matching rule for a demographic reference range based on sex and age brackets.
class DemographicReferenceRule {
  const DemographicReferenceRule({
    this.sex = BiologicalSex.unspecified,
    this.minAge,
    this.maxAge,
    required this.range,
  });

  final BiologicalSex sex;
  final int? minAge;
  final int? maxAge;
  final DemographicReferenceRange range;

  bool matches({BiologicalSex? userSex, int? userAge}) {
    // Check sex matching
    if (sex != BiologicalSex.unspecified) {
      if (userSex != null &&
          userSex != BiologicalSex.unspecified &&
          userSex != sex) {
        return false;
      }
    }

    // Check age matching
    if (userAge != null) {
      if (minAge != null && userAge < minAge!) return false;
      if (maxAge != null && userAge > maxAge!) return false;
    } else {
      // If age is unknown, skip rules that require a specific age threshold (e.g. > 50)
      if (minAge != null && minAge! > 18) return false;
    }

    return true;
  }
}

/// A clinical analyte entry containing LOINC codes, names, and demographic baseline rules.
class DemographicAnalyteEntry {
  const DemographicAnalyteEntry({
    required this.standardCode,
    this.alternateCodes = const [],
    required this.standardName,
    this.alternateNames = const [],
    required this.category,
    required this.rules,
  });

  final String standardCode;
  final List<String> alternateCodes;
  final String standardName;
  final List<String> alternateNames;
  final String category;
  final List<DemographicReferenceRule> rules;

  /// Resolves the most specific matching range for the given profile.
  DemographicReferenceRange? resolveRange(DemographicProfile? profile) {
    if (rules.isEmpty) return null;

    final userSex = profile?.biologicalSex;
    final userAge = profile?.calculateAge();

    // 1. Try exact sex + age match
    for (final rule in rules) {
      if (rule.sex != BiologicalSex.unspecified &&
          rule.sex == userSex &&
          (rule.minAge != null || rule.maxAge != null) &&
          rule.matches(userSex: userSex, userAge: userAge)) {
        return rule.range;
      }
    }

    // 2. Try sex match with general adult age
    for (final rule in rules) {
      if (rule.sex != BiologicalSex.unspecified &&
          rule.sex == userSex &&
          rule.matches(userSex: userSex, userAge: userAge)) {
        return rule.range;
      }
    }

    // 3. Try age match for all sexes
    for (final rule in rules) {
      if (rule.sex == BiologicalSex.unspecified &&
          (rule.minAge != null || rule.maxAge != null) &&
          rule.matches(userSex: userSex, userAge: userAge)) {
        return rule.range;
      }
    }

    // 4. Fallback to default unspecified / all-sex adult rule
    for (final rule in rules) {
      if (rule.sex == BiologicalSex.unspecified &&
          rule.minAge == null &&
          rule.maxAge == null) {
        return rule.range;
      }
    }

    // 5. Ultimate fallback: first available rule
    return rules.first.range;
  }
}

/// Offline bundled catalog of consensus clinical reference intervals
/// across top 50+ routine laboratory analytes based on IFCC, AACC/ADLM, CDC, WHO, and ADA standards.
class DemographicReferenceCatalog {
  const DemographicReferenceCatalog._();

  /// Standard consensus legal disclaimer reminding users that laboratory-specific
  /// instrument ranges always take legal and medical precedence over population baselines.
  static const String clinicalDisclaimer =
      'Consensus demographic baselines are based on published clinical laboratory guidelines '
      '(IFCC, AACC/ADLM, CDC, WHO) for informational context only. Testing laboratory '
      'instrument-specific reference intervals always take medical and legal precedence.';

  static const List<DemographicAnalyteEntry> analytes = [
    // =========================================================================
    // 1. Glycemic & Metabolic
    // =========================================================================
    DemographicAnalyteEntry(
      standardCode: '2345-7',
      alternateCodes: ['2339-0', '15074-8', '41653-7', '14749-6'],
      standardName: 'Blood Glucose',
      alternateNames: [
        'glucose',
        'fasting glucose',
        'fasting blood sugar',
        'serum glucose',
      ],
      category: 'Metabolic',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 70,
            upperBound: 99,
            unit: 'mg/dL',
            standardSource: 'ADA / IFCC',
            stratification: 'Adult (Fasting, 18+ yrs)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '4548-4',
      alternateCodes: ['17856-6', '4544-3'],
      standardName: 'Hemoglobin A1c',
      alternateNames: ['hba1c', 'a1c', 'glycated hemoglobin'],
      category: 'Metabolic',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 4.0,
            upperBound: 5.6,
            unit: '%',
            standardSource: 'ADA / IFCC',
            stratification: 'Adult (18+ yrs)',
          ),
        ),
      ],
    ),

    // =========================================================================
    // 2. Lipids & Cardiovascular
    // =========================================================================
    DemographicAnalyteEntry(
      standardCode: '2093-3',
      alternateCodes: ['35200-5'],
      standardName: 'Total Cholesterol',
      alternateNames: ['cholesterol', 'serum cholesterol'],
      category: 'Lipids',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            upperBound: 200,
            unit: 'mg/dL',
            standardSource: 'NCEP ATP III / AHA',
            stratification: 'Desirable Adult (<200 mg/dL)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '2085-9',
      alternateCodes: ['14646-4'],
      standardName: 'HDL "Good" Cholesterol',
      alternateNames: ['hdl', 'hdl cholesterol', 'high-density lipoprotein'],
      category: 'Lipids',
      rules: [
        DemographicReferenceRule(
          sex: BiologicalSex.male,
          range: DemographicReferenceRange(
            lowerBound: 40,
            unit: 'mg/dL',
            standardSource: 'NCEP ATP III / AHA',
            stratification: 'Adult Male (>=40 mg/dL)',
          ),
        ),
        DemographicReferenceRule(
          sex: BiologicalSex.female,
          range: DemographicReferenceRange(
            lowerBound: 50,
            unit: 'mg/dL',
            standardSource: 'NCEP ATP III / AHA',
            stratification: 'Adult Female (>=50 mg/dL)',
          ),
        ),
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 40,
            unit: 'mg/dL',
            standardSource: 'NCEP ATP III / AHA',
            stratification: 'Adult (all sexes, >=40 mg/dL)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '13457-7',
      alternateCodes: ['18262-6', '2089-1'],
      standardName: 'LDL "Bad" Cholesterol',
      alternateNames: ['ldl', 'ldl cholesterol', 'low-density lipoprotein'],
      category: 'Lipids',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            upperBound: 100,
            unit: 'mg/dL',
            standardSource: 'NCEP ATP III / AHA',
            stratification: 'Optimal Adult (<100 mg/dL)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '2571-8',
      alternateCodes: ['3043-7'],
      standardName: 'Triglycerides',
      alternateNames: ['triglyceride', 'serum triglycerides'],
      category: 'Lipids',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            upperBound: 150,
            unit: 'mg/dL',
            standardSource: 'NCEP ATP III / AHA',
            stratification: 'Normal Adult (<150 mg/dL)',
          ),
        ),
      ],
    ),

    // =========================================================================
    // 3. Renal Function
    // =========================================================================
    DemographicAnalyteEntry(
      standardCode: '2160-0',
      alternateCodes: ['38483-4'],
      standardName: 'Serum Creatinine',
      alternateNames: ['creatinine', 'serum creatinine'],
      category: 'Renal',
      rules: [
        DemographicReferenceRule(
          sex: BiologicalSex.male,
          range: DemographicReferenceRange(
            lowerBound: 0.74,
            upperBound: 1.35,
            unit: 'mg/dL',
            standardSource: 'IFCC / AACC',
            stratification: 'Adult Male (18+ yrs)',
          ),
        ),
        DemographicReferenceRule(
          sex: BiologicalSex.female,
          range: DemographicReferenceRange(
            lowerBound: 0.59,
            upperBound: 1.04,
            unit: 'mg/dL',
            standardSource: 'IFCC / AACC',
            stratification: 'Adult Female (18+ yrs)',
          ),
        ),
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 0.60,
            upperBound: 1.30,
            unit: 'mg/dL',
            standardSource: 'IFCC / AACC',
            stratification: 'Adult (all sexes, 18+ yrs)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '3094-0',
      alternateCodes: ['6299-2'],
      standardName: 'Blood Urea Nitrogen (BUN)',
      alternateNames: ['bun', 'urea nitrogen', 'serum urea'],
      category: 'Renal',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 7,
            upperBound: 20,
            unit: 'mg/dL',
            standardSource: 'AACC / ADLM',
            stratification: 'Adult (18+ yrs)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '33914-3',
      alternateCodes: ['48642-3', '48643-1', '62238-1'],
      standardName: 'eGFR',
      alternateNames: ['egfr', 'glomerular filtration rate', 'estimated gfr'],
      category: 'Renal',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 60,
            unit: 'mL/min/1.73m2',
            standardSource: 'NKF / CKD-EPI',
            stratification: 'Normal Adult (>=60 mL/min/1.73m2)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '14959-1',
      alternateCodes: ['32294-1', '9318-7'],
      standardName: 'Urine Albumin-to-Creatinine Ratio (uACR)',
      alternateNames: [
        'uacr',
        'microalbumin/creatinine ratio',
        'urine microalbumin',
      ],
      category: 'Renal',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            upperBound: 30,
            unit: 'mg/g',
            standardSource: 'ADA / KDIGO',
            stratification: 'Normal Adult (<30 mg/g)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '3084-1',
      alternateCodes: [],
      standardName: 'Serum Uric Acid',
      alternateNames: ['uric acid', 'serum urate'],
      category: 'Renal',
      rules: [
        DemographicReferenceRule(
          sex: BiologicalSex.male,
          range: DemographicReferenceRange(
            lowerBound: 3.4,
            upperBound: 7.0,
            unit: 'mg/dL',
            standardSource: 'AACC / ADLM',
            stratification: 'Adult Male (18+ yrs)',
          ),
        ),
        DemographicReferenceRule(
          sex: BiologicalSex.female,
          range: DemographicReferenceRange(
            lowerBound: 2.4,
            upperBound: 6.0,
            unit: 'mg/dL',
            standardSource: 'AACC / ADLM',
            stratification: 'Adult Female (18+ yrs)',
          ),
        ),
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 2.5,
            upperBound: 7.0,
            unit: 'mg/dL',
            standardSource: 'AACC / ADLM',
            stratification: 'Adult (all sexes)',
          ),
        ),
      ],
    ),

    // =========================================================================
    // 4. Electrolytes & Minerals
    // =========================================================================
    DemographicAnalyteEntry(
      standardCode: '2951-2',
      alternateCodes: ['2947-0'],
      standardName: 'Sodium',
      alternateNames: ['serum sodium', 'na'],
      category: 'Electrolytes',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 135,
            upperBound: 145,
            unit: 'mmol/L',
            standardSource: 'IFCC / AACC',
            stratification: 'Adult (18+ yrs)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '2823-3',
      alternateCodes: ['6298-4'],
      standardName: 'Potassium',
      alternateNames: ['serum potassium', 'k'],
      category: 'Electrolytes',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 3.5,
            upperBound: 5.0,
            unit: 'mmol/L',
            standardSource: 'IFCC / AACC',
            stratification: 'Adult (18+ yrs)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '2075-0',
      alternateCodes: ['2069-3'],
      standardName: 'Chloride',
      alternateNames: ['serum chloride', 'cl'],
      category: 'Electrolytes',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 96,
            upperBound: 106,
            unit: 'mmol/L',
            standardSource: 'IFCC / AACC',
            stratification: 'Adult (18+ yrs)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '2028-9',
      alternateCodes: ['1959-6', '1963-8'],
      standardName: 'Carbon Dioxide (CO2 / Bicarbonate)',
      alternateNames: ['carbon dioxide', 'bicarbonate', 'co2', 'hco3'],
      category: 'Electrolytes',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 23,
            upperBound: 29,
            unit: 'mmol/L',
            standardSource: 'AACC / ADLM',
            stratification: 'Adult (18+ yrs)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '17861-6',
      alternateCodes: ['49765-1', '17862-4'],
      standardName: 'Total Calcium',
      alternateNames: ['calcium', 'serum calcium'],
      category: 'Electrolytes',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 8.5,
            upperBound: 10.2,
            unit: 'mg/dL',
            standardSource: 'IFCC / AACC',
            stratification: 'Adult (18+ yrs)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '1994-3',
      alternateCodes: ['47596-2'],
      standardName: 'Ionized Calcium',
      alternateNames: ['ionized calcium', 'free calcium'],
      category: 'Electrolytes',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 4.6,
            upperBound: 5.3,
            unit: 'mg/dL',
            standardSource: 'IFCC / AACC',
            stratification: 'Adult (18+ yrs)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '19123-9',
      alternateCodes: ['2601-3'],
      standardName: 'Magnesium',
      alternateNames: ['serum magnesium', 'mg'],
      category: 'Electrolytes',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 1.7,
            upperBound: 2.2,
            unit: 'mg/dL',
            standardSource: 'AACC / ADLM',
            stratification: 'Adult (18+ yrs)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '2777-1',
      alternateCodes: [],
      standardName: 'Phosphate (Phosphorus)',
      alternateNames: ['phosphate', 'phosphorus', 'serum phosphate'],
      category: 'Electrolytes',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 2.5,
            upperBound: 4.5,
            unit: 'mg/dL',
            standardSource: 'AACC / ADLM',
            stratification: 'Adult (18+ yrs)',
          ),
        ),
      ],
    ),

    // =========================================================================
    // 5. Hepatic / Liver
    // =========================================================================
    DemographicAnalyteEntry(
      standardCode: '1742-6',
      alternateCodes: ['1743-4'],
      standardName: 'ALT (Alanine Aminotransferase)',
      alternateNames: ['alt', 'sgpt', 'alanine aminotransferase'],
      category: 'Hepatic',
      rules: [
        DemographicReferenceRule(
          sex: BiologicalSex.male,
          range: DemographicReferenceRange(
            lowerBound: 7,
            upperBound: 40,
            unit: 'U/L',
            standardSource: 'ACG / AASLD',
            stratification: 'Adult Male (7–40 U/L)',
          ),
        ),
        DemographicReferenceRule(
          sex: BiologicalSex.female,
          range: DemographicReferenceRange(
            lowerBound: 7,
            upperBound: 35,
            unit: 'U/L',
            standardSource: 'ACG / AASLD',
            stratification: 'Adult Female (7–35 U/L)',
          ),
        ),
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 7,
            upperBound: 40,
            unit: 'U/L',
            standardSource: 'ACG / AASLD',
            stratification: 'Adult (all sexes, 7–40 U/L)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '1920-8',
      alternateCodes: ['1921-6'],
      standardName: 'AST (Aspartate Aminotransferase)',
      alternateNames: ['ast', 'sgot', 'aspartate aminotransferase'],
      category: 'Hepatic',
      rules: [
        DemographicReferenceRule(
          sex: BiologicalSex.male,
          range: DemographicReferenceRange(
            lowerBound: 10,
            upperBound: 40,
            unit: 'U/L',
            standardSource: 'ACG / AASLD',
            stratification: 'Adult Male (10–40 U/L)',
          ),
        ),
        DemographicReferenceRule(
          sex: BiologicalSex.female,
          range: DemographicReferenceRange(
            lowerBound: 9,
            upperBound: 32,
            unit: 'U/L',
            standardSource: 'ACG / AASLD',
            stratification: 'Adult Female (9–32 U/L)',
          ),
        ),
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 10,
            upperBound: 40,
            unit: 'U/L',
            standardSource: 'ACG / AASLD',
            stratification: 'Adult (all sexes)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '6768-6',
      alternateCodes: ['17756-6'],
      standardName: 'Alkaline Phosphatase (ALP)',
      alternateNames: ['alp', 'alkaline phosphatase'],
      category: 'Hepatic',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 44,
            upperBound: 147,
            unit: 'U/L',
            standardSource: 'IFCC / AACC',
            stratification: 'Adult (18+ yrs)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '1975-2',
      alternateCodes: ['1971-1'],
      standardName: 'Total Bilirubin',
      alternateNames: [
        'bilirubin, total',
        'total bilirubin',
        'serum bilirubin',
      ],
      category: 'Hepatic',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 0.2,
            upperBound: 1.2,
            unit: 'mg/dL',
            standardSource: 'AACC / ADLM',
            stratification: 'Adult (18+ yrs)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '1968-7',
      alternateCodes: [],
      standardName: 'Direct Bilirubin',
      alternateNames: ['direct bilirubin', 'conjugated bilirubin'],
      category: 'Hepatic',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 0.0,
            upperBound: 0.3,
            unit: 'mg/dL',
            standardSource: 'AACC / ADLM',
            stratification: 'Adult (18+ yrs)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '1751-7',
      alternateCodes: ['2862-1'],
      standardName: 'Albumin',
      alternateNames: ['serum albumin'],
      category: 'Hepatic',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 3.5,
            upperBound: 5.0,
            unit: 'g/dL',
            standardSource: 'IFCC / AACC',
            stratification: 'Adult (18+ yrs)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '2885-2',
      alternateCodes: [],
      standardName: 'Total Protein',
      alternateNames: ['total protein', 'serum protein'],
      category: 'Hepatic',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 6.0,
            upperBound: 8.3,
            unit: 'g/dL',
            standardSource: 'AACC / ADLM',
            stratification: 'Adult (18+ yrs)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '2324-2',
      alternateCodes: [],
      standardName: 'Gamma-Glutamyl Transferase (GGT)',
      alternateNames: ['ggt', 'gamma-glutamyl transpeptidase'],
      category: 'Hepatic',
      rules: [
        DemographicReferenceRule(
          sex: BiologicalSex.male,
          range: DemographicReferenceRange(
            lowerBound: 9,
            upperBound: 48,
            unit: 'U/L',
            standardSource: 'IFCC / AACC',
            stratification: 'Adult Male (9–48 U/L)',
          ),
        ),
        DemographicReferenceRule(
          sex: BiologicalSex.female,
          range: DemographicReferenceRange(
            lowerBound: 9,
            upperBound: 38,
            unit: 'U/L',
            standardSource: 'IFCC / AACC',
            stratification: 'Adult Female (9–38 U/L)',
          ),
        ),
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 9,
            upperBound: 48,
            unit: 'U/L',
            standardSource: 'IFCC / AACC',
            stratification: 'Adult (all sexes)',
          ),
        ),
      ],
    ),

    // =========================================================================
    // 6. Hematology / Complete Blood Count (CBC)
    // =========================================================================
    DemographicAnalyteEntry(
      standardCode: '718-7',
      alternateCodes: ['30313-1', '20509-6'],
      standardName: 'Hemoglobin',
      alternateNames: ['hgb', 'hemoglobin'],
      category: 'Hematology',
      rules: [
        DemographicReferenceRule(
          sex: BiologicalSex.male,
          range: DemographicReferenceRange(
            lowerBound: 13.8,
            upperBound: 17.2,
            unit: 'g/dL',
            standardSource: 'CDC / WHO',
            stratification: 'Adult Male (13.8–17.2 g/dL)',
          ),
        ),
        DemographicReferenceRule(
          sex: BiologicalSex.female,
          range: DemographicReferenceRange(
            lowerBound: 12.1,
            upperBound: 15.1,
            unit: 'g/dL',
            standardSource: 'CDC / WHO',
            stratification: 'Adult Female (12.1–15.1 g/dL)',
          ),
        ),
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 12.0,
            upperBound: 17.0,
            unit: 'g/dL',
            standardSource: 'CDC / WHO',
            stratification: 'Adult (all sexes, 12.0–17.0 g/dL)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '4544-3',
      alternateCodes: ['20570-8'],
      standardName: 'Hematocrit',
      alternateNames: ['hct', 'hematocrit'],
      category: 'Hematology',
      rules: [
        DemographicReferenceRule(
          sex: BiologicalSex.male,
          range: DemographicReferenceRange(
            lowerBound: 40.7,
            upperBound: 50.3,
            unit: '%',
            standardSource: 'CDC / ICSH',
            stratification: 'Adult Male (40.7–50.3 %)',
          ),
        ),
        DemographicReferenceRule(
          sex: BiologicalSex.female,
          range: DemographicReferenceRange(
            lowerBound: 36.1,
            upperBound: 44.3,
            unit: '%',
            standardSource: 'CDC / ICSH',
            stratification: 'Adult Female (36.1–44.3 %)',
          ),
        ),
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 36.0,
            upperBound: 50.0,
            unit: '%',
            standardSource: 'CDC / ICSH',
            stratification: 'Adult (all sexes, 36.0–50.0 %)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '6690-2',
      alternateCodes: ['26464-8'],
      standardName: 'White Blood Cell Count (WBC)',
      alternateNames: ['wbc', 'leukocytes', 'white blood cells'],
      category: 'Hematology',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 4.5,
            upperBound: 11.0,
            unit: '10*3/uL',
            standardSource: 'ICSH / CDC',
            stratification: 'Adult (4.5–11.0 10^3/uL)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '789-8',
      alternateCodes: ['26453-1'],
      standardName: 'Red Blood Cell Count (RBC)',
      alternateNames: ['rbc', 'erythrocytes', 'red blood cells'],
      category: 'Hematology',
      rules: [
        DemographicReferenceRule(
          sex: BiologicalSex.male,
          range: DemographicReferenceRange(
            lowerBound: 4.7,
            upperBound: 6.1,
            unit: '10*6/uL',
            standardSource: 'ICSH / CDC',
            stratification: 'Adult Male (4.7–6.1 10^6/uL)',
          ),
        ),
        DemographicReferenceRule(
          sex: BiologicalSex.female,
          range: DemographicReferenceRange(
            lowerBound: 4.2,
            upperBound: 5.4,
            unit: '10*6/uL',
            standardSource: 'ICSH / CDC',
            stratification: 'Adult Female (4.2–5.4 10^6/uL)',
          ),
        ),
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 4.2,
            upperBound: 6.0,
            unit: '10*6/uL',
            standardSource: 'ICSH / CDC',
            stratification: 'Adult (all sexes)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '777-3',
      alternateCodes: ['26515-7'],
      standardName: 'Platelets',
      alternateNames: ['platelet count', 'plt', 'thrombocytes'],
      category: 'Hematology',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 150,
            upperBound: 450,
            unit: '10*3/uL',
            standardSource: 'ICSH / CDC',
            stratification: 'Adult (150–450 10^3/uL)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '787-2',
      alternateCodes: [],
      standardName: 'Mean Corpuscular Volume (MCV)',
      alternateNames: ['mcv'],
      category: 'Hematology',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 80,
            upperBound: 100,
            unit: 'fL',
            standardSource: 'ICSH',
            stratification: 'Adult (80–100 fL)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '785-6',
      alternateCodes: [],
      standardName: 'Mean Corpuscular Hemoglobin (MCH)',
      alternateNames: ['mch'],
      category: 'Hematology',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 27,
            upperBound: 33,
            unit: 'pg',
            standardSource: 'ICSH',
            stratification: 'Adult (27–33 pg)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '786-4',
      alternateCodes: [],
      standardName: 'MCHC',
      alternateNames: ['mchc', 'mean corpuscular hemoglobin concentration'],
      category: 'Hematology',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 32,
            upperBound: 36,
            unit: 'g/dL',
            standardSource: 'ICSH',
            stratification: 'Adult (32–36 g/dL)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '788-0',
      alternateCodes: [],
      standardName: 'Red Cell Distribution Width (RDW)',
      alternateNames: ['rdw', 'rdw-cv'],
      category: 'Hematology',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 11.5,
            upperBound: 14.5,
            unit: '%',
            standardSource: 'ICSH',
            stratification: 'Adult (11.5–14.5 %)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '751-8',
      alternateCodes: ['753-4'],
      standardName: 'Absolute Neutrophils',
      alternateNames: [
        'anc',
        'absolute neutrophil count',
        'neutrophils absolute',
      ],
      category: 'Hematology',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 1.8,
            upperBound: 7.8,
            unit: '10*3/uL',
            standardSource: 'ICSH',
            stratification: 'Adult (1.8–7.8 10^3/uL)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '731-0',
      alternateCodes: ['736-9'],
      standardName: 'Absolute Lymphocytes',
      alternateNames: ['absolute lymphocyte count', 'lymphocytes absolute'],
      category: 'Hematology',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 1.0,
            upperBound: 4.8,
            unit: '10*3/uL',
            standardSource: 'ICSH',
            stratification: 'Adult (1.0–4.8 10^3/uL)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '742-7',
      alternateCodes: [],
      standardName: 'Absolute Monocytes',
      alternateNames: ['absolute monocyte count', 'monocytes absolute'],
      category: 'Hematology',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 0.2,
            upperBound: 0.8,
            unit: '10*3/uL',
            standardSource: 'ICSH',
            stratification: 'Adult (0.2–0.8 10^3/uL)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '711-2',
      alternateCodes: [],
      standardName: 'Absolute Eosinophils',
      alternateNames: ['absolute eosinophil count', 'eosinophils absolute'],
      category: 'Hematology',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 0.0,
            upperBound: 0.5,
            unit: '10*3/uL',
            standardSource: 'ICSH',
            stratification: 'Adult (0.0–0.5 10^3/uL)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '704-7',
      alternateCodes: [],
      standardName: 'Absolute Basophils',
      alternateNames: ['absolute basophil count', 'basophils absolute'],
      category: 'Hematology',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 0.0,
            upperBound: 0.2,
            unit: '10*3/uL',
            standardSource: 'ICSH',
            stratification: 'Adult (0.0–0.2 10^3/uL)',
          ),
        ),
      ],
    ),

    // =========================================================================
    // 7. Iron Studies
    // =========================================================================
    DemographicAnalyteEntry(
      standardCode: '2276-4',
      alternateCodes: ['24373-3'],
      standardName: 'Ferritin',
      alternateNames: ['serum ferritin'],
      category: 'Iron',
      rules: [
        DemographicReferenceRule(
          sex: BiologicalSex.male,
          range: DemographicReferenceRange(
            lowerBound: 24,
            upperBound: 336,
            unit: 'ng/mL',
            standardSource: 'WHO / CDC',
            stratification: 'Adult Male (24–336 ng/mL)',
          ),
        ),
        DemographicReferenceRule(
          sex: BiologicalSex.female,
          range: DemographicReferenceRange(
            lowerBound: 11,
            upperBound: 307,
            unit: 'ng/mL',
            standardSource: 'WHO / CDC',
            stratification: 'Adult Female (11–307 ng/mL)',
          ),
        ),
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 15,
            upperBound: 300,
            unit: 'ng/mL',
            standardSource: 'WHO / CDC',
            stratification: 'Adult (all sexes)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '2498-4',
      alternateCodes: [],
      standardName: 'Serum Iron',
      alternateNames: ['iron', 'serum iron'],
      category: 'Iron',
      rules: [
        DemographicReferenceRule(
          sex: BiologicalSex.male,
          range: DemographicReferenceRange(
            lowerBound: 65,
            upperBound: 175,
            unit: 'ug/dL',
            standardSource: 'AACC / ADLM',
            stratification: 'Adult Male (65–175 ug/dL)',
          ),
        ),
        DemographicReferenceRule(
          sex: BiologicalSex.female,
          range: DemographicReferenceRange(
            lowerBound: 50,
            upperBound: 170,
            unit: 'ug/dL',
            standardSource: 'AACC / ADLM',
            stratification: 'Adult Female (50–170 ug/dL)',
          ),
        ),
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 50,
            upperBound: 175,
            unit: 'ug/dL',
            standardSource: 'AACC / ADLM',
            stratification: 'Adult (all sexes)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '2500-7',
      alternateCodes: [],
      standardName: 'Total Iron Binding Capacity (TIBC)',
      alternateNames: ['tibc'],
      category: 'Iron',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 250,
            upperBound: 450,
            unit: 'ug/dL',
            standardSource: 'AACC / ADLM',
            stratification: 'Adult (250–450 ug/dL)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '2502-3',
      alternateCodes: [],
      standardName: 'Transferrin Saturation',
      alternateNames: ['iron saturation', 'transferrin saturation %'],
      category: 'Iron',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 20,
            upperBound: 50,
            unit: '%',
            standardSource: 'AACC / ADLM',
            stratification: 'Adult (20–50 %)',
          ),
        ),
      ],
    ),

    // =========================================================================
    // 8. Endocrine & Thyroid
    // =========================================================================
    DemographicAnalyteEntry(
      standardCode: '3016-3',
      alternateCodes: ['11580-8'],
      standardName: 'TSH (Thyroid Stimulating Hormone)',
      alternateNames: ['tsh', 'thyrotropin'],
      category: 'Endocrine',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 0.40,
            upperBound: 4.00,
            unit: 'mIU/L',
            standardSource: 'ATA / AACE',
            stratification: 'Adult (0.40–4.00 mIU/L)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '3024-7',
      alternateCodes: ['3026-2'],
      standardName: 'Free T4 (Thyroxine)',
      alternateNames: ['free t4', 'ft4', 'free thyroxine'],
      category: 'Endocrine',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 0.8,
            upperBound: 1.8,
            unit: 'ng/dL',
            standardSource: 'ATA / AACE',
            stratification: 'Adult (0.8–1.8 ng/dL)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '3051-6',
      alternateCodes: [],
      standardName: 'Free T3 (Triiodothyronine)',
      alternateNames: ['free t3', 'ft3'],
      category: 'Endocrine',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 2.3,
            upperBound: 4.2,
            unit: 'pg/mL',
            standardSource: 'ATA / AACE',
            stratification: 'Adult (2.3–4.2 pg/mL)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '1989-3',
      alternateCodes: ['62292-8'],
      standardName: '25-Hydroxy Vitamin D',
      alternateNames: ['vitamin d', '25-oh vitamin d', 'calcidiol'],
      category: 'Endocrine',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            lowerBound: 30,
            upperBound: 100,
            unit: 'ng/mL',
            standardSource: 'Endocrine Society',
            stratification: 'Sufficiency (30–100 ng/mL)',
          ),
        ),
      ],
    ),

    // =========================================================================
    // 9. Inflammation
    // =========================================================================
    DemographicAnalyteEntry(
      standardCode: '1988-5',
      alternateCodes: ['30522-7', '76485-2'],
      standardName: 'C-Reactive Protein (CRP)',
      alternateNames: ['crp', 'c-reactive protein'],
      category: 'Inflammation',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            upperBound: 3.0,
            unit: 'mg/L',
            standardSource: 'CDC / AHA',
            stratification: 'Normal Adult (<3.0 mg/L)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '76485-2',
      alternateCodes: [],
      standardName: 'High-Sensitivity CRP (hs-CRP)',
      alternateNames: ['hs-crp', 'high sensitivity crp'],
      category: 'Inflammation',
      rules: [
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            upperBound: 1.0,
            unit: 'mg/L',
            standardSource: 'CDC / AHA',
            stratification: 'Low Cardiovascular Risk (<1.0 mg/L)',
          ),
        ),
      ],
    ),
    DemographicAnalyteEntry(
      standardCode: '4537-7',
      alternateCodes: [],
      standardName: 'Erythrocyte Sedimentation Rate (ESR)',
      alternateNames: ['esr', 'sed rate', 'sedimentation rate'],
      category: 'Inflammation',
      rules: [
        DemographicReferenceRule(
          sex: BiologicalSex.male,
          minAge: 51,
          range: DemographicReferenceRange(
            upperBound: 20,
            unit: 'mm/hr',
            standardSource: 'ICSH',
            stratification: 'Male > 50 yrs (<= 20 mm/hr)',
          ),
        ),
        DemographicReferenceRule(
          sex: BiologicalSex.male,
          maxAge: 50,
          range: DemographicReferenceRange(
            upperBound: 15,
            unit: 'mm/hr',
            standardSource: 'ICSH',
            stratification: 'Male <= 50 yrs (<= 15 mm/hr)',
          ),
        ),
        DemographicReferenceRule(
          sex: BiologicalSex.female,
          minAge: 51,
          range: DemographicReferenceRange(
            upperBound: 30,
            unit: 'mm/hr',
            standardSource: 'ICSH',
            stratification: 'Female > 50 yrs (<= 30 mm/hr)',
          ),
        ),
        DemographicReferenceRule(
          sex: BiologicalSex.female,
          maxAge: 50,
          range: DemographicReferenceRange(
            upperBound: 20,
            unit: 'mm/hr',
            standardSource: 'ICSH',
            stratification: 'Female <= 50 yrs (<= 20 mm/hr)',
          ),
        ),
        DemographicReferenceRule(
          range: DemographicReferenceRange(
            upperBound: 20,
            unit: 'mm/hr',
            standardSource: 'ICSH',
            stratification: 'Adult (all sexes, <= 20 mm/hr)',
          ),
        ),
      ],
    ),
  ];

  static final Map<String, DemographicAnalyteEntry> _byCode = () {
    final map = <String, DemographicAnalyteEntry>{};
    for (final analyte in analytes) {
      map[LoincDictionary.normalizeCode(analyte.standardCode)] = analyte;
      for (final alt in analyte.alternateCodes) {
        map[LoincDictionary.normalizeCode(alt)] = analyte;
      }
    }
    return map;
  }();

  /// Finds a matching [DemographicAnalyteEntry] by code or record name.
  static DemographicAnalyteEntry? findAnalyte({String? code, String? name}) {
    if (code != null && code.trim().isNotEmpty) {
      final normalized = LoincDictionary.normalizeCode(code);
      final match = _byCode[normalized];
      if (match != null) return match;
    }

    if (name != null && name.trim().isNotEmpty) {
      final clean = name.trim().toLowerCase();
      for (final analyte in analytes) {
        if (analyte.standardName.toLowerCase() == clean) return analyte;
        for (final alt in analyte.alternateNames) {
          if (alt == clean ||
              clean.contains(alt) ||
              (alt.length > 3 && clean.startsWith(alt))) {
            return analyte;
          }
        }
      }
    }

    return null;
  }

  /// Finds the demographic consensus reference range for a given [record] and [profile].
  ///
  /// If [targetUnit] is specified (or defaults to [record.unit]), converts the consensus
  /// range bounds to that unit if compatible.
  static DemographicReferenceRange? findReferenceRange(
    HealthRecord record, {
    DemographicProfile? profile,
    String? targetUnit,
  }) {
    final entry = findAnalyte(code: record.code, name: record.name);
    if (entry == null) return null;

    final resolved = entry.resolveRange(profile);
    if (resolved == null) return null;

    final desiredUnit = targetUnit ?? record.unit;
    if (desiredUnit.trim().isNotEmpty &&
        resolved.unit.trim().toLowerCase() !=
            desiredUnit.trim().toLowerCase()) {
      final converted = resolved.convertToUnit(
        desiredUnit,
        code: record.code,
        name: record.name,
      );
      if (converted != null) return converted;
    }

    return resolved;
  }
}
