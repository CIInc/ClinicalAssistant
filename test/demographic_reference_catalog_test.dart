import 'package:clinical_assistant/models/demographic_profile.dart';
import 'package:clinical_assistant/models/health_record.dart';
import 'package:clinical_assistant/terminology/demographic_reference_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DemographicReferenceCatalog', () {
    test('contains 50 or more standard routine clinical analytes', () {
      expect(
        DemographicReferenceCatalog.analytes.length,
        greaterThanOrEqualTo(50),
      );
    });

    test('looks up routine analytes by LOINC code and test name', () {
      final glucoseByCode = DemographicReferenceCatalog.findAnalyte(
        code: '2345-7',
      );
      expect(glucoseByCode, isNotNull);
      expect(glucoseByCode!.standardName, 'Blood Glucose');

      final glucoseByName = DemographicReferenceCatalog.findAnalyte(
        name: 'fasting blood sugar',
      );
      expect(glucoseByName, isNotNull);
      expect(glucoseByName!.standardCode, '2345-7');

      final hba1c = DemographicReferenceCatalog.findAnalyte(code: '4548-4');
      expect(hba1c, isNotNull);
      expect(hba1c!.category, 'Metabolic');

      final sodium = DemographicReferenceCatalog.findAnalyte(
        name: 'Serum Sodium',
      );
      expect(sodium, isNotNull);
      expect(sodium!.standardCode, '2951-2');
    });

    test(
      'resolves sex-stratified reference intervals (Creatinine, Hemoglobin, Ferritin, HDL)',
      () {
        final creatinineRecord = HealthRecord(
          id: 'cr-1',
          name: 'Serum Creatinine',
          value: '1.2',
          unit: 'mg/dL',
          recordedAt: DateTime(2026, 11, 1),
          category: RecordCategory.lab,
          source: 'Test Lab',
          code: '2160-0',
        );

        final maleRange = DemographicReferenceCatalog.findReferenceRange(
          creatinineRecord,
          profile: const DemographicProfile(biologicalSex: BiologicalSex.male),
        );
        expect(maleRange, isNotNull);
        expect(maleRange!.lowerBound, 0.74);
        expect(maleRange.upperBound, 1.35);
        expect(maleRange.stratification, contains('Male'));

        final femaleRange = DemographicReferenceCatalog.findReferenceRange(
          creatinineRecord,
          profile: const DemographicProfile(
            biologicalSex: BiologicalSex.female,
          ),
        );
        expect(femaleRange, isNotNull);
        expect(femaleRange!.lowerBound, 0.59);
        expect(femaleRange.upperBound, 1.04);
        expect(femaleRange.stratification, contains('Female'));

        // Hemoglobin
        final hgbRecord = HealthRecord(
          id: 'hgb-1',
          name: 'Hemoglobin',
          value: '14.0',
          unit: 'g/dL',
          recordedAt: DateTime(2026, 11, 1),
          category: RecordCategory.lab,
          source: 'Test Lab',
          code: '718-7',
        );
        final femaleHgb = DemographicReferenceCatalog.findReferenceRange(
          hgbRecord,
          profile: const DemographicProfile(
            biologicalSex: BiologicalSex.female,
          ),
        );
        expect(femaleHgb!.lowerBound, 12.1);
        expect(femaleHgb.upperBound, 15.1);

        final maleHgb = DemographicReferenceCatalog.findReferenceRange(
          hgbRecord,
          profile: const DemographicProfile(biologicalSex: BiologicalSex.male),
        );
        expect(maleHgb!.lowerBound, 13.8);
        expect(maleHgb.upperBound, 17.2);

        // HDL Cholesterol
        final hdlRecord = HealthRecord(
          id: 'hdl-1',
          name: 'HDL Cholesterol',
          value: '45',
          unit: 'mg/dL',
          recordedAt: DateTime(2026, 11, 1),
          category: RecordCategory.lab,
          source: 'Test Lab',
          code: '2085-9',
        );
        final femaleHdl = DemographicReferenceCatalog.findReferenceRange(
          hdlRecord,
          profile: const DemographicProfile(
            biologicalSex: BiologicalSex.female,
          ),
        );
        expect(femaleHdl!.lowerBound, 50);

        final maleHdl = DemographicReferenceCatalog.findReferenceRange(
          hdlRecord,
          profile: const DemographicProfile(biologicalSex: BiologicalSex.male),
        );
        expect(maleHdl!.lowerBound, 40);
      },
    );

    test('resolves age- and sex-stratified reference intervals (ESR)', () {
      final esrRecord = HealthRecord(
        id: 'esr-1',
        name: 'Erythrocyte Sedimentation Rate (ESR)',
        value: '18',
        unit: 'mm/hr',
        recordedAt: DateTime(2026, 11, 1),
        category: RecordCategory.lab,
        source: 'Test Lab',
        code: '4537-7',
      );

      // Male <= 50
      final youngMaleRange = DemographicReferenceCatalog.findReferenceRange(
        esrRecord,
        profile: const DemographicProfile(
          birthYear: 1995, // ~31 yrs old in 2026
          biologicalSex: BiologicalSex.male,
        ),
      );
      expect(youngMaleRange!.upperBound, 15);

      // Male > 50
      final olderMaleRange = DemographicReferenceCatalog.findReferenceRange(
        esrRecord,
        profile: const DemographicProfile(
          birthYear: 1960, // ~66 yrs old in 2026
          biologicalSex: BiologicalSex.male,
        ),
      );
      expect(olderMaleRange!.upperBound, 20);

      // Female > 50
      final olderFemaleRange = DemographicReferenceCatalog.findReferenceRange(
        esrRecord,
        profile: const DemographicProfile(
          birthYear: 1960,
          biologicalSex: BiologicalSex.female,
        ),
      );
      expect(olderFemaleRange!.upperBound, 30);
    });

    test('evaluates numeric values against demographic baseline bounds', () {
      final glucoseRange = const DemographicReferenceRange(
        lowerBound: 70,
        upperBound: 99,
        unit: 'mg/dL',
        standardSource: 'ADA / IFCC',
        stratification: 'Adult',
      );

      expect(glucoseRange.evaluate(85), HealthReferenceStatus.within);
      expect(glucoseRange.evaluate(65), HealthReferenceStatus.below);
      expect(glucoseRange.evaluate(110), HealthReferenceStatus.above);

      final ldlRange = const DemographicReferenceRange(
        upperBound: 100,
        unit: 'mg/dL',
        standardSource: 'NCEP',
        stratification: 'Optimal Adult',
      );
      expect(ldlRange.evaluate(90), HealthReferenceStatus.within);
      expect(ldlRange.evaluate(120), HealthReferenceStatus.above);

      final hdlRange = const DemographicReferenceRange(
        lowerBound: 40,
        unit: 'mg/dL',
        standardSource: 'NCEP',
        stratification: 'Adult Male',
      );
      expect(hdlRange.evaluate(50), HealthReferenceStatus.within);
      expect(hdlRange.evaluate(35), HealthReferenceStatus.below);
    });

    test(
      'converts demographic reference range into compatible target units',
      () {
        final glucoseRecord = HealthRecord(
          id: 'glu-si',
          name: 'Blood Glucose',
          value: '5.2',
          unit: 'mmol/L',
          recordedAt: DateTime(2026, 11, 1),
          category: RecordCategory.lab,
          source: 'European Health System',
          code: '2345-7',
        );

        final convertedRange = DemographicReferenceCatalog.findReferenceRange(
          glucoseRecord,
          targetUnit: 'mmol/L',
        );
        expect(convertedRange, isNotNull);
        expect(convertedRange!.unit, 'mmol/L');
        // 70 mg/dL * 0.0555 ~ 3.9 mmol/L, 99 mg/dL * 0.0555 ~ 5.5 mmol/L
        expect(convertedRange.lowerBound, closeTo(3.9, 0.1));
        expect(convertedRange.upperBound, closeTo(5.5, 0.1));
      },
    );

    test('provides required clinical disclaimer', () {
      expect(
        DemographicReferenceCatalog.clinicalDisclaimer,
        contains(
          'instrument-specific reference intervals always take medical and legal precedence',
        ),
      );
    });
  });
}
