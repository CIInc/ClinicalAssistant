import 'package:clinical_assistant/exports/health_export_service.dart';
import 'package:clinical_assistant/models/doctor_visit_preparation.dart';
import 'package:clinical_assistant/models/health_record.dart';
import 'package:clinical_assistant/models/symptom_details.dart';
import 'package:clinical_assistant/ui/export/doctor_visit_wizard_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'DoctorVisitPreparationConfig supports includeSymptomBurden and smart suggestion',
    () {
      final now = DateTime.now();
      final records = [
        HealthRecord(
          id: 'sym-1',
          name: 'Migraine',
          value: 'Severe',
          unit: '',
          recordedAt: now.subtract(const Duration(days: 2)),
          category: RecordCategory.symptom,
          source: 'Manual Entry',
          sourceData: SymptomDetails(
            name: 'Migraine',
            severity: SymptomSeverity.severe,
            onsetAt: now.subtract(const Duration(days: 2)),
            resolvedAt: now.subtract(const Duration(days: 1)),
            functionalDisability: FunctionalDisabilityLevel.severe,
            rescueMedications: const ['Sumatriptan 50mg'],
          ).withSourceData(null),
        ),
      ];

      final suggestions = DoctorVisitPreparationConfig.generateSmartSuggestions(
        records: records,
        specialty: DoctorVisitSpecialty.annualWellness,
      );
      expect(suggestions.any((s) => s.contains('symptom episode')), isTrue);

      final config = DoctorVisitPreparationConfig();
      expect(config.includeSymptomBurden, isTrue);
      expect(
        config.copyWith(includeSymptomBurden: false).includeSymptomBurden,
        isFalse,
      );
    },
  );

  test(
    'HealthExportService generates Doctor Visit PDF with Symptom Flare & Functional Burden',
    () async {
      final records = [
        HealthRecord(
          id: 'sym-1',
          name: 'Migraine',
          value: 'Severe',
          unit: '',
          recordedAt: DateTime(2026, 11, 5, 9, 0),
          category: RecordCategory.symptom,
          source: 'Manual Entry',
          sourceData: SymptomDetails(
            name: 'Migraine',
            severity: SymptomSeverity.severe,
            onsetAt: DateTime(2026, 11, 5, 9, 0),
            resolvedAt: DateTime(2026, 11, 6, 9, 0),
            peakNumericSeverity: 9,
            functionalDisability: FunctionalDisabilityLevel.severe,
            rescueMedications: const ['Sumatriptan 50mg'],
          ).withSourceData(null),
        ),
      ];

      final exporter = HealthExportService();
      final pdfWithBurden = await exporter.buildDoctorVisitSummaryPdfDocument(
        records,
        config: DoctorVisitPreparationConfig(includeSymptomBurden: true),
      );
      final bytesWithBurden = await pdfWithBurden.save();

      final pdfWithoutBurden = await exporter
          .buildDoctorVisitSummaryPdfDocument(
            records,
            config: DoctorVisitPreparationConfig(includeSymptomBurden: false),
          );
      final bytesWithoutBurden = await pdfWithoutBurden.save();

      expect(bytesWithBurden.length, greaterThan(bytesWithoutBurden.length));
    },
  );

  testWidgets('DoctorVisitWizardSheet exposes Symptom Burden toggle', (
    tester,
  ) async {
    DoctorVisitPreparationConfig? generatedConfig;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DoctorVisitWizardSheet(
            records: const [],
            onGenerate: (config) {
              generatedConfig = config;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Advance through wizard steps to reach Step 4 (Agenda & Questions)
    for (var step = 0; step < 4; step++) {
      final nextBtn = find.byKey(const ValueKey('wizard-next-btn'));
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();
    }

    final toggle = find.byKey(
      const ValueKey('wizard-include-symptom-burden-toggle'),
    );
    await tester.ensureVisible(toggle);
    expect(toggle, findsOneWidget);

    await tester.tap(toggle);
    await tester.pumpAndSettle();

    final generateBtn = find.byKey(const ValueKey('wizard-generate-btn'));
    await tester.ensureVisible(generateBtn);
    await tester.tap(generateBtn);
    await tester.pumpAndSettle();

    expect(generatedConfig, isNotNull);
    expect(generatedConfig!.includeSymptomBurden, isFalse);
  });
}
