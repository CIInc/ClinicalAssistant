import 'package:flutter_test/flutter_test.dart';
import 'package:clinical_assistant/exports/health_export_service.dart';
import 'package:clinical_assistant/models/doctor_visit_preparation.dart';
import 'package:clinical_assistant/models/health_record.dart';

void main() {
  test(
    'buildDoctorVisitSummaryPdfDocument includes drug safety notices table',
    () async {
      final exporter = HealthExportService();
      final records = [
        HealthRecord(
          id: 'med-1',
          name: 'Valsartan 80 mg',
          value: '80 mg daily',
          unit: 'mg',
          recordedAt: DateTime(2026, 1, 15),
          source: 'Health',
          category: RecordCategory.medication,
        ),
        HealthRecord(
          id: 'med-2',
          name: 'Ciprofloxacin 500 mg',
          value: '500 mg bid',
          unit: 'mg',
          recordedAt: DateTime(2026, 1, 15),
          source: 'Health',
          category: RecordCategory.medication,
        ),
      ];

      final pdf = await exporter.buildDoctorVisitSummaryPdfDocument(
        records,
        config: DoctorVisitPreparationConfig(
          specialty: DoctorVisitSpecialty.annualWellness,
          includeDrugSafetyAdvisories: true,
        ),
      );

      final bytes = await pdf.save();
      expect(bytes, isNotEmpty);
      expect(bytes.length, greaterThan(1000));
    },
  );

  test(
    'buildDoctorVisitSummaryPdfDocument respects includeDrugSafetyAdvisories = false',
    () async {
      final exporter = HealthExportService();
      final records = [
        HealthRecord(
          id: 'med-1',
          name: 'Valsartan 80 mg',
          value: '80 mg daily',
          unit: 'mg',
          recordedAt: DateTime(2026, 1, 15),
          source: 'Health',
          category: RecordCategory.medication,
        ),
      ];

      final pdfWith = await exporter.buildDoctorVisitSummaryPdfDocument(
        records,
        config: DoctorVisitPreparationConfig(
          specialty: DoctorVisitSpecialty.annualWellness,
          includeDrugSafetyAdvisories: true,
        ),
      );
      final bytesWith = await pdfWith.save();

      final pdfWithout = await exporter.buildDoctorVisitSummaryPdfDocument(
        records,
        config: DoctorVisitPreparationConfig(
          specialty: DoctorVisitSpecialty.annualWellness,
          includeDrugSafetyAdvisories: false,
        ),
      );
      final bytesWithout = await pdfWithout.save();

      expect(bytesWith, isNotEmpty);
      expect(bytesWithout, isNotEmpty);
      // PDF with safety advisories table and disclaimer contains more elements/bytes
      expect(bytesWith.length, greaterThan(bytesWithout.length));
    },
  );
}
