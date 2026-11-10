import 'package:clinical_assistant/models/demographic_profile.dart';
import 'package:clinical_assistant/models/health_record.dart';
import 'package:clinical_assistant/ui/records/record_details_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RecordDetailsSheet Demographic Baseline & Dual-Range Display', () {
    testWidgets(
      'displays source-reported badge AND secondary consensus baseline when source range exists',
      (WidgetTester tester) async {
        final record = HealthRecord(
          id: 'glucose-1',
          name: 'Blood Glucose',
          value: '85',
          unit: 'mg/dL',
          recordedAt: DateTime(2026, 11, 1, 8, 30),
          category: RecordCategory.lab,
          source: 'Quest Diagnostics',
          code: '2345-7',
          referenceRange: '70 – 99 mg/dL',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: RecordDetailsSheet(
                record: record,
                isNumeric: true,
                demographicProfile: const DemographicProfile(
                  birthYear: 1985,
                  biologicalSex: BiologicalSex.male,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Source-reported range badge
        expect(
          find.textContaining('Within range (70 – 99 mg/dL)'),
          findsOneWidget,
        );
        expect(find.text('· Source-reported'), findsOneWidget);

        // 2. Secondary consensus demographic baseline container
        expect(
          find.byKey(
            const ValueKey('consensus-demographic-baseline-container'),
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining('Consensus Baseline: 70 – 99 mg/dL'),
          findsOneWidget,
        );
        expect(find.textContaining('ADA / IFCC'), findsWidgets);
        expect(
          find.textContaining(
            'Testing laboratory instrument-specific reference intervals always take medical and legal precedence',
          ),
          findsWidgets,
        );

        // 3. Detail line in test information section
        expect(find.text('Consensus demographic baseline'), findsOneWidget);
      },
    );

    testWidgets(
      'displays consensus baseline badge and fallback banner when source range is missing',
      (WidgetTester tester) async {
        final record = HealthRecord(
          id: 'creatinine-no-range',
          name: 'Serum Creatinine',
          value: '0.85',
          unit: 'mg/dL',
          recordedAt: DateTime(2026, 11, 1, 9, 0),
          category: RecordCategory.lab,
          source: 'Hospital Portal',
          code: '2160-0',
          referenceRange: null, // No source range provided
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: RecordDetailsSheet(
                record: record,
                isNumeric: true,
                demographicProfile: const DemographicProfile(
                  birthYear: 1990,
                  biologicalSex: BiologicalSex.female,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Should NOT show source-reported tag
        expect(find.text('· Source-reported'), findsNothing);

        // Shows demographic baseline status badge with female-stratified range (0.59 – 1.04 mg/dL)
        expect(
          find.byKey(const ValueKey('demographic-baseline-status-badge')),
          findsOneWidget,
        );
        expect(
          find.textContaining('Within consensus baseline (0.59 – 1.04 mg/dL)'),
          findsOneWidget,
        );
        expect(find.textContaining('IFCC / AACC norm'), findsOneWidget);

        // Shows fallback informational banner with legal disclaimer
        expect(
          find.byKey(const ValueKey('demographic-baseline-fallback-banner')),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            'No source reference range provided (Adult Female (18+ yrs))',
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            'Testing laboratory instrument-specific reference intervals always take medical and legal precedence',
          ),
          findsWidgets,
        );
      },
    );
  });
}
