import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:clinical_assistant/models/demographic_profile.dart';
import 'package:clinical_assistant/models/health_record.dart';
import 'package:clinical_assistant/ui/records/record_details_sheet.dart';

void main() {
  testWidgets(
    'RecordDetailsSheet renders immunization forecast banner for immunization records',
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
            body: RecordDetailsSheet(
              record: fluRecord,
              isNumeric: false,
              demographicProfile: const DemographicProfile(birthYear: 1985),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('record-immunization-forecast-banner')),
        findsOneWidget,
      );
      expect(find.textContaining('Influenza'), findsWidgets);
      expect(
        find.textContaining(
          'Annual seasonal influenza vaccination recommended',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('CDC / ACIP adult immunization guidance'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'RecordDetailsSheet does not render immunization forecast banner for lab records',
    (tester) async {
      final labRecord = HealthRecord(
        id: 'lab-1',
        name: 'Hemoglobin A1c',
        value: '5.6',
        unit: '%',
        recordedAt: DateTime(2026, 10, 15),
        source: 'LabCorp',
        category: RecordCategory.lab,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RecordDetailsSheet(record: labRecord, isNumeric: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('record-immunization-forecast-banner')),
        findsNothing,
      );
    },
  );
}
