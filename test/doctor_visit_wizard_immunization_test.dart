import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:clinical_assistant/models/doctor_visit_preparation.dart';
import 'package:clinical_assistant/models/health_record.dart';
import 'package:clinical_assistant/ui/export/doctor_visit_wizard_sheet.dart';

void main() {
  test(
    'generateSmartSuggestions includes immunization booster recommendations',
    () {
      // Outdated Tdap from 12 years ago
      final oldTdap = HealthRecord(
        id: 'td-1',
        name: 'Boostrix (Tdap)',
        value: 'Administered',
        unit: 'dose',
        recordedAt: DateTime(2012, 1, 1),
        source: 'Health',
        category: RecordCategory.immunization,
        code: '115',
      );

      final suggestions = DoctorVisitPreparationConfig.generateSmartSuggestions(
        records: [oldTdap],
        specialty: DoctorVisitSpecialty.annualWellness,
      );

      expect(
        suggestions.any(
          (s) => s.contains('Tdap / Td') && s.toLowerCase().contains('overdue'),
        ),
        isTrue,
      );
    },
  );

  testWidgets(
    'DoctorVisitWizardSheet shows immunization toggle in Step 4 and includes in config',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      DoctorVisitPreparationConfig? generatedConfig;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DoctorVisitWizardSheet(
              records: [
                HealthRecord(
                  id: 'flu-1',
                  name: 'Fluzone',
                  value: 'Administered',
                  unit: 'dose',
                  recordedAt: DateTime(2025, 10, 1),
                  source: 'Health',
                  category: RecordCategory.immunization,
                ),
              ],
              onGenerate: (config) {
                generatedConfig = config;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Navigate to Step 4
      for (var i = 0; i < 4; i++) {
        final nextBtn = find.byKey(const ValueKey('wizard-next-btn'));
        await tester.ensureVisible(nextBtn);
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();
      }

      // Check Step 4 has the toggle
      final toggleFinder = find.byKey(
        const ValueKey('wizard-include-immunization-forecast-toggle'),
      );
      expect(toggleFinder, findsOneWidget);
      expect(
        find.text('Include Immunization & Booster Checklist'),
        findsOneWidget,
      );

      // Toggle it to false
      await tester.ensureVisible(toggleFinder);
      await tester.tap(toggleFinder);
      await tester.pumpAndSettle();

      // Click Generate Summary
      final generateBtn = find.byKey(const ValueKey('wizard-generate-btn'));
      await tester.ensureVisible(generateBtn);
      await tester.tap(generateBtn);
      await tester.pumpAndSettle();

      expect(generatedConfig, isNotNull);
      expect(generatedConfig!.includeImmunizationForecast, isFalse);
    },
  );
}
