import 'package:flutter_test/flutter_test.dart';
import 'package:clinical_assistant/models/demographic_profile.dart';
import 'package:clinical_assistant/models/health_record.dart';
import 'package:clinical_assistant/terminology/immunization_forecast_engine.dart';

void main() {
  group('ImmunizationForecastEngine Matcher', () {
    test('matches COVID-19 by CVX and name', () {
      final cvxRecord = HealthRecord(
        id: 'imm-1',
        name: 'COVID-19 vaccine',
        value: 'Administered',
        unit: 'dose',
        recordedAt: DateTime(2025, 10, 1),
        source: 'Health',
        category: RecordCategory.immunization,
        code: '208',
      );
      final tradeNameRecord = HealthRecord(
        id: 'imm-2',
        name: 'Spikevax 2024-2025 Formula',
        value: 'Administered',
        unit: 'dose',
        recordedAt: DateTime(2025, 10, 1),
        source: 'Health',
        category: RecordCategory.immunization,
      );
      expect(
        ImmunizationForecastEngine.matchSeries(cvxRecord),
        VaccineSeries.covid19,
      );
      expect(
        ImmunizationForecastEngine.matchSeries(tradeNameRecord),
        VaccineSeries.covid19,
      );
    });

    test('matches Influenza by CVX and trade names', () {
      final fluCvx = HealthRecord(
        id: 'flu-1',
        name: 'Influenza vaccine',
        value: 'Administered',
        unit: 'dose',
        recordedAt: DateTime(2025, 9, 15),
        source: 'Health',
        category: RecordCategory.immunization,
        code: '158',
      );
      final fluzone = HealthRecord(
        id: 'flu-2',
        name: 'Fluzone High-Dose Quadrivalent',
        value: 'Administered',
        unit: 'dose',
        recordedAt: DateTime(2025, 9, 15),
        source: 'Health',
        category: RecordCategory.immunization,
      );
      expect(
        ImmunizationForecastEngine.matchSeries(fluCvx),
        VaccineSeries.influenza,
      );
      expect(
        ImmunizationForecastEngine.matchSeries(fluzone),
        VaccineSeries.influenza,
      );
    });

    test('matches Tdap by CVX and keywords', () {
      final tdap = HealthRecord(
        id: 'tdap-1',
        name: 'Boostrix (Tdap)',
        value: 'Administered',
        unit: 'dose',
        recordedAt: DateTime(2020, 5, 1),
        source: 'Health',
        category: RecordCategory.immunization,
        code: '115',
      );
      expect(ImmunizationForecastEngine.matchSeries(tdap), VaccineSeries.tdap);
    });

    test('matches Zoster (Shingles) by CVX and Shingrix name', () {
      final shingrix = HealthRecord(
        id: 'zost-1',
        name: 'Shingrix (zoster vaccine recombinant)',
        value: 'Administered',
        unit: 'dose',
        recordedAt: DateTime(2024, 3, 1),
        source: 'Health',
        category: RecordCategory.immunization,
        code: '187',
      );
      expect(
        ImmunizationForecastEngine.matchSeries(shingrix),
        VaccineSeries.zoster,
      );
    });

    test('returns null for non-immunization records', () {
      final lab = HealthRecord(
        id: 'lab-1',
        name: 'Hemoglobin A1c',
        value: '5.6',
        unit: '%',
        recordedAt: DateTime(2025, 1, 1),
        source: 'Lab',
        category: RecordCategory.lab,
      );
      expect(ImmunizationForecastEngine.matchSeries(lab), isNull);
    });
  });

  group('ImmunizationForecastEngine Evaluations', () {
    final asOfDate = DateTime(2026, 11, 15);

    test('evaluates COVID-19 booster schedule', () {
      // Recent dose (2 months ago)
      final recentDose = HealthRecord(
        id: 'cov-1',
        name: 'COVID-19 Updated Booster',
        value: 'Administered',
        unit: 'dose',
        recordedAt: DateTime(2026, 9, 1),
        source: 'Health',
        category: RecordCategory.immunization,
        code: '310',
      );
      final forecastRecent = ImmunizationForecastEngine.evaluate(
        records: [recentDose],
        asOfDate: asOfDate,
      ).firstWhere((e) => e.series == VaccineSeries.covid19);

      expect(forecastRecent.status, ImmunizationForecastStatus.upToDate);
      expect(forecastRecent.doseCount, 1);
      expect(forecastRecent.nextDueDate, DateTime(2027, 9, 1));

      // Overdue dose (14 months ago)
      final oldDose = HealthRecord(
        id: 'cov-2',
        name: 'COVID-19 Updated Booster',
        value: 'Administered',
        unit: 'dose',
        recordedAt: DateTime(2025, 8, 1),
        source: 'Health',
        category: RecordCategory.immunization,
        code: '310',
      );
      final forecastOld = ImmunizationForecastEngine.evaluate(
        records: [oldDose],
        asOfDate: asOfDate,
      ).firstWhere((e) => e.series == VaccineSeries.covid19);

      expect(forecastOld.status, ImmunizationForecastStatus.overdue);
    });

    test('evaluates Seasonal Flu booster schedule', () {
      // Flu vaccine received in current season (Oct 2026 for Nov 2026 as-of)
      final currentFlu = HealthRecord(
        id: 'flu-1',
        name: 'Fluzone Quadrivalent',
        value: 'Administered',
        unit: 'dose',
        recordedAt: DateTime(2026, 10, 10),
        source: 'Health',
        category: RecordCategory.immunization,
      );
      final forecastCurrent = ImmunizationForecastEngine.evaluate(
        records: [currentFlu],
        asOfDate: asOfDate,
      ).firstWhere((e) => e.series == VaccineSeries.influenza);

      expect(forecastCurrent.status, ImmunizationForecastStatus.upToDate);

      // Flu vaccine from previous year (Oct 2025)
      final pastFlu = HealthRecord(
        id: 'flu-2',
        name: 'Fluzone Quadrivalent',
        value: 'Administered',
        unit: 'dose',
        recordedAt: DateTime(2025, 10, 10),
        source: 'Health',
        category: RecordCategory.immunization,
      );
      final forecastPast = ImmunizationForecastEngine.evaluate(
        records: [pastFlu],
        asOfDate: asOfDate,
      ).firstWhere((e) => e.series == VaccineSeries.influenza);

      expect(forecastPast.status, ImmunizationForecastStatus.overdue);
    });

    test('evaluates Tdap / Td 10-year interval schedule', () {
      // Tdap given 4 years ago
      final tdapRecent = HealthRecord(
        id: 'td-1',
        name: 'Boostrix (Tdap)',
        value: 'Administered',
        unit: 'dose',
        recordedAt: DateTime(2022, 6, 1),
        source: 'Health',
        category: RecordCategory.immunization,
        code: '115',
      );
      final forecastRecent = ImmunizationForecastEngine.evaluate(
        records: [tdapRecent],
        asOfDate: asOfDate,
      ).firstWhere((e) => e.series == VaccineSeries.tdap);

      expect(forecastRecent.status, ImmunizationForecastStatus.upToDate);

      // Tdap given 11 years ago
      final tdapOld = HealthRecord(
        id: 'td-2',
        name: 'Boostrix (Tdap)',
        value: 'Administered',
        unit: 'dose',
        recordedAt: DateTime(2015, 6, 1),
        source: 'Health',
        category: RecordCategory.immunization,
        code: '115',
      );
      final forecastOld = ImmunizationForecastEngine.evaluate(
        records: [tdapOld],
        asOfDate: asOfDate,
      ).firstWhere((e) => e.series == VaccineSeries.tdap);

      expect(forecastOld.status, ImmunizationForecastStatus.overdue);
    });

    test('evaluates Zoster based on age and dose completion', () {
      const youngProfile = DemographicProfile(birthYear: 1996); // Age 30
      const seniorProfile = DemographicProfile(birthYear: 1966); // Age 60

      // For age 30 with no records
      final youngForecast = ImmunizationForecastEngine.evaluate(
        records: [],
        demographicProfile: youngProfile,
        asOfDate: asOfDate,
      ).firstWhere((e) => e.series == VaccineSeries.zoster);
      expect(
        youngForecast.status,
        ImmunizationForecastStatus.notYetRecommended,
      );

      // For age 60 with no records
      final seniorForecast = ImmunizationForecastEngine.evaluate(
        records: [],
        demographicProfile: seniorProfile,
        asOfDate: asOfDate,
      ).firstWhere((e) => e.series == VaccineSeries.zoster);
      expect(
        seniorForecast.status,
        ImmunizationForecastStatus.recommendedByAge,
      );

      // For age 60 with 1 dose
      final dose1 = HealthRecord(
        id: 'z-1',
        name: 'Shingrix',
        value: 'Administered',
        unit: 'dose',
        recordedAt: DateTime(2026, 8, 1),
        source: 'Health',
        category: RecordCategory.immunization,
        code: '187',
      );
      final singleDoseForecast = ImmunizationForecastEngine.evaluate(
        records: [dose1],
        demographicProfile: seniorProfile,
        asOfDate: asOfDate,
      ).firstWhere((e) => e.series == VaccineSeries.zoster);
      expect(singleDoseForecast.status, ImmunizationForecastStatus.dueSoon);

      // For age 60 with 2 doses
      final dose2 = HealthRecord(
        id: 'z-2',
        name: 'Shingrix',
        value: 'Administered',
        unit: 'dose',
        recordedAt: DateTime(2026, 10, 15),
        source: 'Health',
        category: RecordCategory.immunization,
        code: '187',
      );
      final completeForecast = ImmunizationForecastEngine.evaluate(
        records: [dose1, dose2],
        demographicProfile: seniorProfile,
        asOfDate: asOfDate,
      ).firstWhere((e) => e.series == VaccineSeries.zoster);
      expect(completeForecast.status, ImmunizationForecastStatus.completed);
    });

    test('evaluates Pneumococcal based on age 65 threshold', () {
      const senior70 = DemographicProfile(birthYear: 1956); // Age 70
      const adult40 = DemographicProfile(birthYear: 1986); // Age 40

      final seniorForecast = ImmunizationForecastEngine.evaluate(
        records: [],
        demographicProfile: senior70,
        asOfDate: asOfDate,
      ).firstWhere((e) => e.series == VaccineSeries.pneumococcal);
      expect(
        seniorForecast.status,
        ImmunizationForecastStatus.recommendedByAge,
      );

      final adultForecast = ImmunizationForecastEngine.evaluate(
        records: [],
        demographicProfile: adult40,
        asOfDate: asOfDate,
      ).firstWhere((e) => e.series == VaccineSeries.pneumococcal);
      expect(
        adultForecast.status,
        ImmunizationForecastStatus.notYetRecommended,
      );

      // When dose recorded
      final pneuRecord = HealthRecord(
        id: 'pneu-1',
        name: 'Prevnar 20',
        value: 'Administered',
        unit: 'dose',
        recordedAt: DateTime(2025, 4, 1),
        source: 'Health',
        category: RecordCategory.immunization,
        code: '216',
      );
      final doneForecast = ImmunizationForecastEngine.evaluate(
        records: [pneuRecord],
        demographicProfile: senior70,
        asOfDate: asOfDate,
      ).firstWhere((e) => e.series == VaccineSeries.pneumococcal);
      expect(doneForecast.status, ImmunizationForecastStatus.completed);
    });

    test('evaluates single record correctly', () {
      final fluRecord = HealthRecord(
        id: 'flu-rec',
        name: 'Fluzone',
        value: 'Administered',
        unit: 'dose',
        recordedAt: DateTime(2026, 10, 1),
        source: 'Health',
        category: RecordCategory.immunization,
      );

      final singleResult = ImmunizationForecastEngine.evaluateSingleRecord(
        fluRecord,
        asOfDate: asOfDate,
      );

      expect(singleResult, isNotNull);
      expect(singleResult!.series, VaccineSeries.influenza);
      expect(singleResult.status, ImmunizationForecastStatus.upToDate);
      expect(
        ImmunizationForecastEngine.clinicalDisclaimer,
        contains('CDC / ACIP adult immunization guidance'),
      );
    });
  });
}
