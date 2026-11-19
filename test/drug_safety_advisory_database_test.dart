import 'package:flutter_test/flutter_test.dart';
import 'package:clinical_assistant/models/health_record.dart';
import 'package:clinical_assistant/safety/drug_safety_advisory_database.dart';

void main() {
  group('DrugSafetyAdvisoryDatabase Matching', () {
    test(
      'matches openFDA Class II recall for Valsartan by brand and generic',
      () {
        final genericMed = HealthRecord(
          id: 'med-1',
          name: 'Valsartan 80 mg oral tablet',
          value: '80 mg daily',
          unit: 'mg',
          recordedAt: DateTime(2026, 1, 15),
          source: 'Health',
          category: RecordCategory.medication,
        );
        final brandMed = HealthRecord(
          id: 'med-2',
          name: 'Diovan 160 mg',
          value: '160 mg daily',
          unit: 'mg',
          recordedAt: DateTime(2026, 1, 15),
          source: 'Health',
          category: RecordCategory.medication,
        );

        final genericMatches = DrugSafetyAdvisoryDatabase.matchAdvisories(
          genericMed,
        );
        final brandMatches = DrugSafetyAdvisoryDatabase.matchAdvisories(
          brandMed,
        );

        expect(genericMatches, isNotEmpty);
        expect(
          genericMatches.any(
            (a) =>
                a.id == 'fda-recall-valsartan-ndma' &&
                a.type == DrugSafetyAdvisoryType.fdaRecall &&
                a.recallClass == DrugRecallClass.classII,
          ),
          isTrue,
        );

        expect(brandMatches, isNotEmpty);
        expect(
          brandMatches.any((a) => a.id == 'fda-recall-valsartan-ndma'),
          isTrue,
        );
      },
    );

    test(
      'matches openFDA Class I market withdrawal for Ranitidine / Zantac',
      () {
        final zantac = HealthRecord(
          id: 'med-zan',
          name: 'Zantac 150 mg tablet',
          value: '150 mg as needed',
          unit: 'mg',
          recordedAt: DateTime(2026, 1, 15),
          source: 'Health',
          category: RecordCategory.medication,
        );

        final matches = DrugSafetyAdvisoryDatabase.matchAdvisories(zantac);
        expect(matches, isNotEmpty);
        final recall = matches.firstWhere(
          (a) => a.id == 'fda-recall-ranitidine-withdrawal',
        );
        expect(recall.recallClass, DrugRecallClass.classI);
        expect(recall.title, contains('Market Withdrawal'));
      },
    );

    test('matches openFDA recall for Metformin ER', () {
      final metformin = HealthRecord(
        id: 'med-met',
        name: 'Metformin ER 500 mg',
        value: '500 mg with dinner',
        unit: 'mg',
        recordedAt: DateTime(2026, 1, 15),
        source: 'Health',
        category: RecordCategory.medication,
      );

      final matches = DrugSafetyAdvisoryDatabase.matchAdvisories(metformin);
      expect(
        matches.any((a) => a.id == 'fda-recall-metformin-er-ndma'),
        isTrue,
      );
    });

    test('matches FDA Boxed Warning for Fluoroquinolones (Ciprofloxacin)', () {
      final cipro = HealthRecord(
        id: 'med-cipro',
        name: 'Ciprofloxacin 500 mg oral tablet',
        value: '500 mg bid',
        unit: 'mg',
        recordedAt: DateTime(2026, 2, 1),
        source: 'Health',
        category: RecordCategory.medication,
      );

      final matches = DrugSafetyAdvisoryDatabase.matchAdvisories(cipro);
      expect(matches, isNotEmpty);
      final warning = matches.firstWhere(
        (a) => a.id == 'fda-boxed-fluoroquinolones-tendon',
      );
      expect(warning.type, DrugSafetyAdvisoryType.boxedWarning);
      expect(warning.summary, contains('tendons'));
      expect(
        warning.advisoryInstructions,
        contains('Contact your doctor immediately'),
      );
    });

    test(
      'matches FDA Boxed Warning for NSAIDs (Ibuprofen, Naproxen, Celebrex)',
      () {
        final celebrex = HealthRecord(
          id: 'med-cel',
          name: 'Celebrex 200 mg capsule',
          value: '200 mg daily',
          unit: 'mg',
          recordedAt: DateTime(2026, 2, 1),
          source: 'Health',
          category: RecordCategory.medication,
        );

        final matches = DrugSafetyAdvisoryDatabase.matchAdvisories(celebrex);
        expect(matches, isNotEmpty);
        final warning = matches.firstWhere(
          (a) => a.id == 'fda-boxed-nsaids-cv-gi',
        );
        expect(warning.type, DrugSafetyAdvisoryType.boxedWarning);
        expect(warning.title, contains('Cardiovascular'));
      },
    );

    test('matches FDA Boxed Warning for Anticoagulants (Warfarin)', () {
      final warfarin = HealthRecord(
        id: 'med-war',
        name: 'Coumadin 5 mg tablet',
        value: '5 mg daily',
        unit: 'mg',
        recordedAt: DateTime(2026, 2, 1),
        source: 'Health',
        category: RecordCategory.medication,
      );

      final matches = DrugSafetyAdvisoryDatabase.matchAdvisories(warfarin);
      expect(matches.any((a) => a.id == 'fda-boxed-warfarin-bleeding'), isTrue);
    });

    test(
      'returns empty list for non-medication records or medications with no advisories',
      () {
        final labRecord = HealthRecord(
          id: 'lab-1',
          name: 'Serum Potassium',
          value: '4.2',
          unit: 'mmol/L',
          recordedAt: DateTime(2026, 2, 1),
          source: 'LabCorp',
          category: RecordCategory.lab,
        );
        final benignMed = HealthRecord(
          id: 'med-art',
          name: 'Artificial Tears Eye Drops',
          value: '1-2 drops as needed',
          unit: 'drops',
          recordedAt: DateTime(2026, 2, 1),
          source: 'Health',
          category: RecordCategory.medication,
        );

        expect(DrugSafetyAdvisoryDatabase.matchAdvisories(labRecord), isEmpty);
        expect(DrugSafetyAdvisoryDatabase.matchAdvisories(benignMed), isEmpty);
      },
    );
  });

  group('DrugSafetyAdvisoryDatabase Evaluation & Evaluation Sets', () {
    test('evaluates collection of records and deduplicates', () {
      final records = [
        HealthRecord(
          id: 'med-1',
          name: 'Valsartan 80 mg',
          value: '80 mg',
          unit: 'mg',
          recordedAt: DateTime(2026, 1, 1),
          source: 'Health',
          category: RecordCategory.medication,
        ),
        HealthRecord(
          id: 'med-2',
          name: 'Ciprofloxacin 500 mg',
          value: '500 mg',
          unit: 'mg',
          recordedAt: DateTime(2026, 1, 1),
          source: 'Health',
          category: RecordCategory.medication,
        ),
        HealthRecord(
          id: 'lab-1',
          name: 'Blood Glucose',
          value: '95',
          unit: 'mg/dL',
          recordedAt: DateTime(2026, 1, 1),
          source: 'Lab',
          category: RecordCategory.lab,
        ),
      ];

      final alerts = DrugSafetyAdvisoryDatabase.evaluate(records);
      expect(alerts.length, greaterThanOrEqualTo(2));
      expect(alerts.any((a) => a.record.id == 'med-1'), isTrue);
      expect(alerts.any((a) => a.record.id == 'med-2'), isTrue);
      expect(alerts.any((a) => a.record.id == 'lab-1'), isFalse);
    });

    test('clinical disclaimer is non-alarmist and educational', () {
      expect(
        DrugSafetyAdvisoryDatabase.clinicalDisclaimer,
        contains('FDA safety advisories, recalls, and boxed warnings'),
      );
      expect(
        DrugSafetyAdvisoryDatabase.clinicalDisclaimer,
        contains('Do not discontinue or alter prescription medications'),
      );
    });
  });
}
