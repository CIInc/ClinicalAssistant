import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:clinical_assistant/models/demographic_profile.dart';
import 'package:clinical_assistant/models/health_record.dart';
import 'package:clinical_assistant/ui/records/records_page.dart';

void main() {
  testWidgets(
    'RecordsPage renders ImmunizationScheduleOverviewCard when filtered by immunization',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final fluRecord = HealthRecord(
        id: 'flu-1',
        name: 'Fluzone Quadrivalent',
        value: 'Administered',
        unit: 'dose',
        recordedAt: DateTime(2026, 10, 15),
        source: 'Health',
        category: RecordCategory.immunization,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RecordsPage(
              records: [fluRecord],
              initialCategory: RecordCategory.immunization,
              demographicProfile: const DemographicProfile(birthYear: 1980),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Card is displayed
      expect(
        find.byKey(const ValueKey('immunization-schedule-overview-card')),
        findsOneWidget,
      );
      expect(find.text('CDC Adult Immunization Schedule'), findsOneWidget);

      // Card has toggle button
      final toggleBtn = find.byKey(
        const ValueKey('immunization-overview-toggle-btn'),
      );
      expect(toggleBtn, findsOneWidget);
      expect(find.text('View'), findsOneWidget);

      // Tap View to expand
      await tester.tap(toggleBtn);
      await tester.pumpAndSettle();

      expect(find.text('Hide'), findsOneWidget);
      expect(find.text('COVID-19 Updated Booster'), findsOneWidget);
      expect(
        find.text('Tdap / Td (Tetanus, Diphtheria, Pertussis)'),
        findsOneWidget,
      );

      // Tap Hide to collapse
      await tester.tap(toggleBtn);
      await tester.pumpAndSettle();
      expect(find.text('View'), findsOneWidget);
    },
  );

  testWidgets(
    'RecordsPage does not render ImmunizationScheduleOverviewCard when not filtered by immunization',
    (tester) async {
      final fluRecord = HealthRecord(
        id: 'flu-1',
        name: 'Fluzone Quadrivalent',
        value: 'Administered',
        unit: 'dose',
        recordedAt: DateTime(2026, 10, 15),
        source: 'Health',
        category: RecordCategory.immunization,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RecordsPage(
              records: [fluRecord],
              initialCategory: RecordCategory.vital,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('immunization-schedule-overview-card')),
        findsNothing,
      );
    },
  );
}
