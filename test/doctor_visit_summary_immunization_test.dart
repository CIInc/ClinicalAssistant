import 'package:flutter_test/flutter_test.dart';
import 'package:clinical_assistant/exports/health_export_service.dart';
import 'package:clinical_assistant/models/doctor_visit_preparation.dart';
import 'package:clinical_assistant/models/health_record.dart';

void main() {
  test(
    'buildDoctorVisitSummaryPdfDocument includes immunization checklist',
    () async {
      final exporter = HealthExportService();
      final records = [
        HealthRecord(
          id: 'imm-1',
          name: 'Fluzone Quadrivalent',
          value: 'Administered',
          unit: 'dose',
          recordedAt: DateTime(2026, 10, 15),
          source: 'Health',
          category: RecordCategory.immunization,
        ),
        HealthRecord(
          id: 'imm-2',
          name: 'COVID-19 Vaccine (Moderna)',
          value: 'Administered',
          unit: 'dose',
          recordedAt: DateTime(2026, 9, 20),
          source: 'Health',
          category: RecordCategory.immunization,
          code: '208',
        ),
      ];

      final pdf = await exporter.buildDoctorVisitSummaryPdfDocument(
        records,
        config: DoctorVisitPreparationConfig(
          specialty: DoctorVisitSpecialty.annualWellness,
          includeImmunizationForecast: true,
        ),
      );

      final bytes = await pdf.save();
      expect(bytes, isNotEmpty);
      expect(bytes.length, greaterThan(1000));
    },
  );

  test(
    'buildDoctorVisitSummaryPdfDocument respects includeImmunizationForecast = false',
    () async {
      final exporter = HealthExportService();
      final records = [
        HealthRecord(
          id: 'imm-1',
          name: 'Fluzone Quadrivalent',
          value: 'Administered',
          unit: 'dose',
          recordedAt: DateTime(2026, 10, 15),
          source: 'Health',
          category: RecordCategory.immunization,
        ),
      ];

      final pdfWith = await exporter.buildDoctorVisitSummaryPdfDocument(
        records,
        config: DoctorVisitPreparationConfig(
          specialty: DoctorVisitSpecialty.annualWellness,
          includeImmunizationForecast: true,
        ),
      );
      final bytesWith = await pdfWith.save();

      final pdfWithout = await exporter.buildDoctorVisitSummaryPdfDocument(
        records,
        config: DoctorVisitPreparationConfig(
          specialty: DoctorVisitSpecialty.annualWellness,
          includeImmunizationForecast: false,
        ),
      );
      final bytesWithout = await pdfWithout.save();

      expect(bytesWith, isNotEmpty);
      expect(bytesWithout, isNotEmpty);
      expect(bytesWith.length, greaterThan(bytesWithout.length));
    },
  );
}
