import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:clinical_assistant/models/doctor_visit_preparation.dart';
import 'package:clinical_assistant/models/health_record.dart';
import 'package:clinical_assistant/ui/export/doctor_visit_wizard_sheet.dart';

void main() {
  test('generateSmartSuggestions includes FDA drug safety advisory items', () {
    final valsartan = HealthRecord(
      id: 'med-val',
      name: 'Valsartan 160 mg',
      value: '160 mg daily',
      unit: 'mg',
      recordedAt: DateTime(2026, 1, 1),
      source: 'Health',
      category: RecordCategory.medication,
    );

    final suggestions = DoctorVisitPreparationConfig.generateSmartSuggestions(
      records: [valsartan],
      specialty: DoctorVisitSpecialty.annualWellness,
    );

    expect(
      suggestions.any(
        (s) =>
            s.contains('Valsartan') &&
            s.contains('FDA Recall') &&
            s.contains('NDMA'),
      ),
      isTrue,
    );
  });

  testWidgets(
    'DoctorVisitWizardSheet displays safety advisory toggle in Step 4 and updates config',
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
                  id: 'med-1',
                  name: 'Valsartan',
                  value: '80 mg',
                  unit: 'mg',
                  recordedAt: DateTime(2026, 1, 1),
                  source: 'Health',
                  category: RecordCategory.medication,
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

      // Check Step 4 has the safety advisory toggle
      final toggleFinder = find.byKey(
        const ValueKey('wizard-include-safety-advisories-toggle'),
      );
      expect(toggleFinder, findsOneWidget);
      expect(
        find.text('Include Medication Safety Notices & Recalls'),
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
      expect(generatedConfig!.includeDrugSafetyAdvisories, isFalse);
    },
  );
}
