import 'package:clinical_assistant/models/health_record.dart';
import 'package:clinical_assistant/models/symptom_details.dart';
import 'package:clinical_assistant/records/manual_record_entry_sheet.dart';
import 'package:clinical_assistant/ui/records/records_page.dart';
import 'package:clinical_assistant/ui/records/symptom_burden_heatmap_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'SymptomBurdenHeatmapCard renders metrics, heatmap days, and day selection',
    (tester) async {
      final records = [
        HealthRecord(
          id: 'ep-1',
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
            resolvedAt: DateTime(2026, 11, 6, 15, 0),
            functionalDisability: FunctionalDisabilityLevel.moderate,
            rescueMedications: const ['Sumatriptan 50mg'],
          ).withSourceData(null),
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SymptomBurdenHeatmapCard(
                records: records,
                initialMonth: DateTime(2026, 11, 1),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('symptom-burden-heatmap-card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('symptom-metric-episode-days')),
        findsOneWidget,
      );
      expect(find.text('Sumatriptan 50mg: 1×'), findsOneWidget);

      // Tap day 5 to reveal selected day episode details
      await tester.tap(find.byKey(const ValueKey('symptom-heatmap-day-5')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('symptom-heatmap-selected-day-panel')),
        findsOneWidget,
      );
      expect(find.textContaining('Migraine'), findsOneWidget);
      expect(find.textContaining('Impact: Moderate'), findsOneWidget);
    },
  );

  testWidgets(
    'RecordsPage displays SymptomBurdenHeatmapCard when filtered to Symptoms',
    (tester) async {
      final records = [
        HealthRecord(
          id: 'ep-1',
          name: 'Asthma flare',
          value: 'Moderate',
          unit: '',
          recordedAt: DateTime.now(),
          category: RecordCategory.symptom,
          source: 'Manual Entry',
          sourceData: SymptomDetails(
            name: 'Asthma flare',
            severity: SymptomSeverity.moderate,
            onsetAt: DateTime.now(),
            functionalDisability: FunctionalDisabilityLevel.mild,
          ).withSourceData(null),
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RecordsPage(
              records: records,
              initialCategory: RecordCategory.symptom,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('symptom-burden-heatmap-card')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'ManualRecordEntrySheet saves symptom episode with disability, duration, and rescue meds',
    (tester) async {
      List<HealthRecord>? saved;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ManualRecordEntrySheet(
              onSave: (records) async {
                saved = records;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Symptom entry type
      await tester.ensureVisible(find.text('Symptom'));
      await tester.tap(find.text('Symptom'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('manual-symptom-name')),
        'Cluster headache',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('manual-symptom-duration-4 hr')),
      );
      await tester.tap(
        find.byKey(const ValueKey('manual-symptom-duration-4 hr')),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('manual-symptom-rescue-meds')),
        'Oxygen, Sumatriptan',
      );

      await tester.ensureVisible(find.text('Save Symptom to Vault'));
      await tester.tap(find.text('Save Symptom to Vault'));
      await tester.pumpAndSettle();

      expect(saved, isNotNull);
      expect(saved, hasLength(1));
      final details = SymptomDetails.fromRecord(saved!.single);
      expect(details.name, 'Cluster headache');
      expect(details.formattedDuration, '4h');
      expect(details.rescueMedications, ['Oxygen', 'Sumatriptan']);
    },
  );
}
