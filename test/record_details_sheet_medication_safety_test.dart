import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:clinical_assistant/models/health_record.dart';
import 'package:clinical_assistant/ui/records/record_details_sheet.dart';

void main() {
  testWidgets(
    'RecordDetailsSheet renders drug safety advisory banner for affected medication',
    (tester) async {
      final cipro = HealthRecord(
        id: 'med-cipro',
        name: 'Ciprofloxacin 500 mg',
        value: '500 mg twice daily',
        unit: 'mg',
        recordedAt: DateTime(2026, 2, 1),
        source: 'Health',
        category: RecordCategory.medication,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RecordDetailsSheet(record: cipro, isNumeric: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(
          const ValueKey(
            'record-drug-safety-advisory-banner-fda-boxed-fluoroquinolones-tendon',
          ),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('FDA Boxed Warning'), findsWidgets);
      expect(find.textContaining('Tendinitis, Tendon Rupture'), findsOneWidget);
      expect(
        find.textContaining('Contact your doctor immediately'),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'FDA safety advisories, recalls, and boxed warnings',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'RecordDetailsSheet does not render safety advisory banner for lab record',
    (tester) async {
      final lab = HealthRecord(
        id: 'lab-1',
        name: 'Lipid Panel',
        value: 'Normal',
        unit: 'panel',
        recordedAt: DateTime(2026, 2, 1),
        source: 'LabCorp',
        category: RecordCategory.lab,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RecordDetailsSheet(record: lab, isNumeric: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget.key is ValueKey<String> &&
              (widget.key as ValueKey<String>).value.startsWith(
                'record-drug-safety-advisory-banner-',
              ),
        ),
        findsNothing,
      );
    },
  );
}
