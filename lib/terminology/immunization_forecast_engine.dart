import '../models/demographic_profile.dart';
import '../models/health_record.dart';
import '../models/immunization_forecast.dart';

export '../models/immunization_forecast.dart';

/// Deterministic on-device evaluation engine for adult immunization schedules
/// conforming to CDC Advisory Committee on Immunization Practices (ACIP) guidelines.
class ImmunizationForecastEngine {
  const ImmunizationForecastEngine._();

  /// Standard consensus legal disclaimer reminding users that CDC/ACIP guidance
  /// is for informational context only and personal medical advice should be sought.
  static const String clinicalDisclaimer =
      'CDC / ACIP adult immunization guidance is provided for personal health planning '
      'and educational reference only. Individual vaccination schedules, timing, and '
      'medical contraindications should always be determined in consultation with your healthcare provider.';

  /// Resolves the canonical [VaccineSeries] for a given [HealthRecord] using
  /// CDC CVX terminology codes and normalized vaccine trade/generic names.
  static VaccineSeries? matchSeries(HealthRecord record) {
    if (record.category != RecordCategory.immunization) return null;

    final code = (record.code ?? '').trim().toLowerCase();
    final name = record.name.trim().toLowerCase();

    // 1. COVID-19
    // CVX: 207, 208, 212, 217, 218, 219, 221, 228, 229, 230, 300, 301, 302, 308, 309, 310, 311, 312, 313
    if (const {
          '207',
          '208',
          '212',
          '217',
          '218',
          '219',
          '221',
          '228',
          '229',
          '230',
          '300',
          '301',
          '302',
          '308',
          '309',
          '310',
          '311',
          '312',
          '313',
        }.contains(code) ||
        name.contains('covid') ||
        name.contains('sars-cov') ||
        name.contains('moderna') ||
        name.contains('pfizer') ||
        name.contains('biontech') ||
        name.contains('novavax') ||
        name.contains('comirnaty') ||
        name.contains('spikevax')) {
      return VaccineSeries.covid19;
    }

    // 2. Influenza (Seasonal Flu)
    // CVX: 88, 135, 140, 141, 144, 149, 150, 151, 153, 155, 158, 161, 166, 168, 171, 185, 186, 197, 200, 201, 202, 205, 231
    if (const {
          '88',
          '135',
          '140',
          '141',
          '144',
          '149',
          '150',
          '151',
          '153',
          '155',
          '158',
          '161',
          '166',
          '168',
          '171',
          '185',
          '186',
          '197',
          '200',
          '201',
          '202',
          '205',
          '231',
        }.contains(code) ||
        name.contains('influenza') ||
        name.contains('flu') ||
        name.contains('fluzone') ||
        name.contains('flulaval') ||
        name.contains('fluarix') ||
        name.contains('flublok') ||
        name.contains('flucelvax') ||
        name.contains('afluria')) {
      return VaccineSeries.influenza;
    }

    // 3. Tdap / Td (Tetanus, Diphtheria, Pertussis)
    // CVX: 09, 9, 113, 115, 138, 139
    if (const {'09', '9', '113', '115', '138', '139'}.contains(code) ||
        name.contains('tdap') ||
        name.contains('adacel') ||
        name.contains('boostrix') ||
        (name.contains('tetanus') && name.contains('diphtheria')) ||
        name == 'td' ||
        name.contains('td booster')) {
      return VaccineSeries.tdap;
    }

    // 4. Zoster (Shingles / Shingrix)
    // CVX: 187 (Shingrix), 121 (Zostavax)
    if (const {'187', '121'}.contains(code) ||
        name.contains('zoster') ||
        name.contains('shingrix') ||
        name.contains('shingles')) {
      return VaccineSeries.zoster;
    }

    // 5. Pneumococcal (Pneumonia)
    // CVX: 33, 109, 133, 152, 215, 216
    if (const {'33', '109', '133', '152', '215', '216'}.contains(code) ||
        name.contains('pneumococcal') ||
        name.contains('prevnar') ||
        name.contains('vaxneuvance') ||
        name.contains('pneumovax')) {
      return VaccineSeries.pneumococcal;
    }

    // 6. Hepatitis B
    // CVX: 08, 8, 43, 44, 45, 51, 102, 104, 110, 146, 189, 193, 220
    if (const {
          '08',
          '8',
          '43',
          '44',
          '45',
          '51',
          '102',
          '104',
          '110',
          '146',
          '189',
          '193',
          '220',
        }.contains(code) ||
        name.contains('hepatitis b') ||
        name.contains('hepb') ||
        name.contains('engerix') ||
        name.contains('recombivax') ||
        name.contains('heplisav') ||
        name.contains('prehevbrio')) {
      return VaccineSeries.hepatitisB;
    }

    // 7. HPV
    // CVX: 62, 165
    if (const {'62', '165'}.contains(code) ||
        name.contains('hpv') ||
        name.contains('gardasil') ||
        name.contains('human papillomavirus')) {
      return VaccineSeries.hpv;
    }

    // 8. MMR
    // CVX: 03, 3, 94
    if (const {'03', '3', '94'}.contains(code) ||
        name.contains('mmr') ||
        name.contains('measles') ||
        name.contains('mumps') ||
        name.contains('rubella')) {
      return VaccineSeries.mmr;
    }

    // 9. Varicella
    // CVX: 21
    if (code == '21' ||
        name.contains('varicella') ||
        name.contains('chickenpox') ||
        name.contains('varivax')) {
      return VaccineSeries.varicella;
    }

    return null;
  }

  /// Evaluates the complete CDC/ACIP adult immunization forecast across all supported
  /// vaccine series using the patient's recorded history and demographic profile.
  static List<ImmunizationForecastEntry> evaluate({
    required List<HealthRecord> records,
    DemographicProfile? demographicProfile,
    DateTime? asOfDate,
  }) {
    final today = asOfDate ?? DateTime.now();
    final patientAge = demographicProfile?.calculateAge(
      currentYear: today.year,
    );

    // Group immunization records by recognized series
    final grouped = <VaccineSeries, List<HealthRecord>>{};
    for (final r in records) {
      if (r.category != RecordCategory.immunization) continue;
      final series = matchSeries(r);
      if (series != null) {
        grouped.putIfAbsent(series, () => <HealthRecord>[]).add(r);
      }
    }

    // Sort each group chronologically (newest first)
    for (final list in grouped.values) {
      list.sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    }

    final entries = <ImmunizationForecastEntry>[];

    // Evaluate standard adult series in order of clinical frequency
    entries.add(
      _evaluateCovid19(grouped[VaccineSeries.covid19] ?? const [], today),
    );
    entries.add(
      _evaluateInfluenza(grouped[VaccineSeries.influenza] ?? const [], today),
    );
    entries.add(_evaluateTdap(grouped[VaccineSeries.tdap] ?? const [], today));
    entries.add(
      _evaluateZoster(
        grouped[VaccineSeries.zoster] ?? const [],
        today,
        patientAge,
      ),
    );
    entries.add(
      _evaluatePneumococcal(
        grouped[VaccineSeries.pneumococcal] ?? const [],
        today,
        patientAge,
      ),
    );
    entries.add(
      _evaluateHepatitisB(
        grouped[VaccineSeries.hepatitisB] ?? const [],
        today,
        patientAge,
      ),
    );

    // Optional series if recorded
    if (grouped.containsKey(VaccineSeries.hpv)) {
      entries.add(_evaluateHpv(grouped[VaccineSeries.hpv]!, today, patientAge));
    }
    if (grouped.containsKey(VaccineSeries.mmr)) {
      entries.add(_evaluateMmr(grouped[VaccineSeries.mmr]!, today));
    }
    if (grouped.containsKey(VaccineSeries.varicella)) {
      entries.add(_evaluateVaricella(grouped[VaccineSeries.varicella]!, today));
    }

    return entries;
  }

  /// Evaluates an individual immunization record against its series forecast.
  static ImmunizationForecastEntry? evaluateSingleRecord(
    HealthRecord record, {
    List<HealthRecord>? allRecords,
    DemographicProfile? demographicProfile,
    DateTime? asOfDate,
  }) {
    final series = matchSeries(record);
    if (series == null) return null;

    final effectiveRecords = allRecords == null || allRecords.isEmpty
        ? [record]
        : (allRecords.contains(record) ? allRecords : [...allRecords, record]);

    final forecast = evaluate(
      records: effectiveRecords,
      demographicProfile: demographicProfile,
      asOfDate: asOfDate,
    );

    return forecast.cast<ImmunizationForecastEntry?>().firstWhere(
      (entry) => entry?.series == series,
      orElse: () => null,
    );
  }

  // --- Series Evaluation Logic ---

  static ImmunizationForecastEntry _evaluateCovid19(
    List<HealthRecord> records,
    DateTime today,
  ) {
    const series = VaccineSeries.covid19;
    if (records.isEmpty) {
      return const ImmunizationForecastEntry(
        series: series,
        seriesName: 'COVID-19 Updated Booster',
        status: ImmunizationForecastStatus.overdue,
        doseCount: 0,
        intervalRuleDescription:
            'Annual updated formula recommended for all adults.',
        clinicalRationale: 'No COVID-19 vaccination recorded on file.',
      );
    }

    final latest = records.first.recordedAt;
    final daysElapsed = today.difference(latest).inDays;
    final nextDue = latest.add(const Duration(days: 365));

    if (daysElapsed < 335) {
      return ImmunizationForecastEntry(
        series: series,
        seriesName: 'COVID-19 Updated Booster',
        status: ImmunizationForecastStatus.upToDate,
        lastDoseDate: latest,
        doseCount: records.length,
        nextDueDate: nextDue,
        intervalRuleDescription:
            'Annual updated formula recommended for all adults.',
        clinicalRationale:
            'Updated booster received $daysElapsed days ago. Next booster due in autumn/annually.',
        matchedRecords: records,
      );
    } else if (daysElapsed <= 365) {
      return ImmunizationForecastEntry(
        series: series,
        seriesName: 'COVID-19 Updated Booster',
        status: ImmunizationForecastStatus.dueSoon,
        lastDoseDate: latest,
        doseCount: records.length,
        nextDueDate: nextDue,
        intervalRuleDescription:
            'Annual updated formula recommended for all adults.',
        clinicalRationale:
            'Annual booster interval approaching (1 year anniversary on ${nextDue.month}/${nextDue.day}/${nextDue.year}).',
        matchedRecords: records,
      );
    } else {
      return ImmunizationForecastEntry(
        series: series,
        seriesName: 'COVID-19 Updated Booster',
        status: ImmunizationForecastStatus.overdue,
        lastDoseDate: latest,
        doseCount: records.length,
        nextDueDate: nextDue,
        intervalRuleDescription:
            'Annual updated formula recommended for all adults.',
        clinicalRationale:
            'More than 1 year ($daysElapsed days) has elapsed since your last recorded COVID-19 vaccination.',
        matchedRecords: records,
      );
    }
  }

  static ImmunizationForecastEntry _evaluateInfluenza(
    List<HealthRecord> records,
    DateTime today,
  ) {
    const series = VaccineSeries.influenza;
    if (records.isEmpty) {
      return const ImmunizationForecastEntry(
        series: series,
        seriesName: 'Influenza (Seasonal Flu)',
        status: ImmunizationForecastStatus.overdue,
        doseCount: 0,
        intervalRuleDescription:
            'Annual seasonal influenza vaccination recommended every autumn.',
        clinicalRationale:
            'No seasonal flu vaccination recorded on file for the current season.',
      );
    }

    final latest = records.first.recordedAt;
    final daysElapsed = today.difference(latest).inDays;
    final nextDue = latest.add(const Duration(days: 365));

    if (daysElapsed < 335) {
      return ImmunizationForecastEntry(
        series: series,
        seriesName: 'Influenza (Seasonal Flu)',
        status: ImmunizationForecastStatus.upToDate,
        lastDoseDate: latest,
        doseCount: records.length,
        nextDueDate: nextDue,
        intervalRuleDescription:
            'Annual seasonal influenza vaccination recommended every autumn.',
        clinicalRationale:
            'Seasonal influenza dose received within the past year ($daysElapsed days ago).',
        matchedRecords: records,
      );
    } else if (daysElapsed <= 365) {
      return ImmunizationForecastEntry(
        series: series,
        seriesName: 'Influenza (Seasonal Flu)',
        status: ImmunizationForecastStatus.dueSoon,
        lastDoseDate: latest,
        doseCount: records.length,
        nextDueDate: nextDue,
        intervalRuleDescription:
            'Annual seasonal influenza vaccination recommended every autumn.',
        clinicalRationale:
            'Annual influenza vaccination due soon for the upcoming season.',
        matchedRecords: records,
      );
    } else {
      return ImmunizationForecastEntry(
        series: series,
        seriesName: 'Influenza (Seasonal Flu)',
        status: ImmunizationForecastStatus.overdue,
        lastDoseDate: latest,
        doseCount: records.length,
        nextDueDate: nextDue,
        intervalRuleDescription:
            'Annual seasonal influenza vaccination recommended every autumn.',
        clinicalRationale:
            'Last seasonal flu shot was recorded $daysElapsed days ago (> 1 year).',
        matchedRecords: records,
      );
    }
  }

  static ImmunizationForecastEntry _evaluateTdap(
    List<HealthRecord> records,
    DateTime today,
  ) {
    const series = VaccineSeries.tdap;
    if (records.isEmpty) {
      return const ImmunizationForecastEntry(
        series: series,
        seriesName: 'Tdap / Td (Tetanus, Diphtheria, Pertussis)',
        status: ImmunizationForecastStatus.overdue,
        doseCount: 0,
        intervalRuleDescription:
            '1 dose Tdap, then Td or Tdap booster every 10 years.',
        clinicalRationale:
            'No recorded tetanus booster on file within recommended 10-year interval.',
      );
    }

    final latest = records.first.recordedAt;
    final daysElapsed = today.difference(latest).inDays;
    // 10 years ~ 3650 days. Due soon window: last 6 months (3470 days).
    final nextDue = latest.add(const Duration(days: 3650));

    if (daysElapsed < 3470) {
      return ImmunizationForecastEntry(
        series: series,
        seriesName: 'Tdap / Td (Tetanus, Diphtheria, Pertussis)',
        status: ImmunizationForecastStatus.upToDate,
        lastDoseDate: latest,
        doseCount: records.length,
        nextDueDate: nextDue,
        intervalRuleDescription:
            '1 dose Tdap, then Td or Tdap booster every 10 years.',
        clinicalRationale:
            'Tetanus/diphtheria protection up to date. Next 10-year booster due in ${(3650 - daysElapsed) ~/ 365} years.',
        matchedRecords: records,
      );
    } else if (daysElapsed <= 3650) {
      return ImmunizationForecastEntry(
        series: series,
        seriesName: 'Tdap / Td (Tetanus, Diphtheria, Pertussis)',
        status: ImmunizationForecastStatus.dueSoon,
        lastDoseDate: latest,
        doseCount: records.length,
        nextDueDate: nextDue,
        intervalRuleDescription:
            '1 dose Tdap, then Td or Tdap booster every 10 years.',
        clinicalRationale:
            '10-year tetanus booster interval is approaching within 6 months.',
        matchedRecords: records,
      );
    } else {
      return ImmunizationForecastEntry(
        series: series,
        seriesName: 'Tdap / Td (Tetanus, Diphtheria, Pertussis)',
        status: ImmunizationForecastStatus.overdue,
        lastDoseDate: latest,
        doseCount: records.length,
        nextDueDate: nextDue,
        intervalRuleDescription:
            '1 dose Tdap, then Td or Tdap booster every 10 years.',
        clinicalRationale:
            'Last tetanus booster was $daysElapsed days ago (> 10 years). Booster recommended.',
        matchedRecords: records,
      );
    }
  }

  static ImmunizationForecastEntry _evaluateZoster(
    List<HealthRecord> records,
    DateTime today,
    int? patientAge,
  ) {
    const series = VaccineSeries.zoster;
    if (patientAge != null && patientAge < 50) {
      return ImmunizationForecastEntry(
        series: series,
        seriesName: 'Zoster (Shingles / Shingrix)',
        status: ImmunizationForecastStatus.notYetRecommended,
        doseCount: records.length,
        intervalRuleDescription:
            '2-dose series for adults age 50 and older (2–6 months apart).',
        clinicalRationale:
            'Routinely recommended beginning at age 50 (current approx. age: $patientAge).',
        matchedRecords: records,
      );
    }

    if (records.isEmpty) {
      return const ImmunizationForecastEntry(
        series: series,
        seriesName: 'Zoster (Shingles / Shingrix)',
        status: ImmunizationForecastStatus.recommendedByAge,
        doseCount: 0,
        intervalRuleDescription:
            '2-dose series for adults age 50 and older (2–6 months apart).',
        clinicalRationale:
            'CDC routinely recommends Shingrix (2 doses) for all adults age 50 and older to prevent shingles and postherpetic neuralgia.',
      );
    }

    if (records.length >= 2) {
      return ImmunizationForecastEntry(
        series: series,
        seriesName: 'Zoster (Shingles / Shingrix)',
        status: ImmunizationForecastStatus.completed,
        lastDoseDate: records.first.recordedAt,
        doseCount: records.length,
        intervalRuleDescription:
            '2-dose series for adults age 50 and older (2–6 months apart).',
        clinicalRationale:
            'Complete 2-dose series recorded. Durable protection; no routine booster needed.',
        matchedRecords: records,
      );
    }

    // 1 dose recorded: check 2–6 month spacing window
    final dose1Date = records.first.recordedAt;
    final daysElapsed = today.difference(dose1Date).inDays;
    final dose2Earliest = dose1Date.add(const Duration(days: 60)); // 2 months
    final dose2Latest = dose1Date.add(const Duration(days: 180)); // 6 months

    if (daysElapsed < 60) {
      return ImmunizationForecastEntry(
        series: series,
        seriesName: 'Zoster (Shingles / Shingrix)',
        status: ImmunizationForecastStatus.upToDate,
        lastDoseDate: dose1Date,
        doseCount: 1,
        nextDueDate: dose2Earliest,
        intervalRuleDescription:
            '2-dose series for adults age 50 and older (2–6 months apart).',
        clinicalRationale:
            'Dose 1 recorded ($daysElapsed days ago). Dose 2 window opens at 2 months (${dose2Earliest.month}/${dose2Earliest.day}/${dose2Earliest.year}).',
        matchedRecords: records,
      );
    } else if (daysElapsed <= 180) {
      return ImmunizationForecastEntry(
        series: series,
        seriesName: 'Zoster (Shingles / Shingrix)',
        status: ImmunizationForecastStatus.dueSoon,
        lastDoseDate: dose1Date,
        doseCount: 1,
        nextDueDate: dose2Latest,
        intervalRuleDescription:
            '2-dose series for adults age 50 and older (2–6 months apart).',
        clinicalRationale:
            'Dose 2 of 2-dose series is due now (recommended within 2 to 6 months of Dose 1).',
        matchedRecords: records,
      );
    } else {
      return ImmunizationForecastEntry(
        series: series,
        seriesName: 'Zoster (Shingles / Shingrix)',
        status: ImmunizationForecastStatus.overdue,
        lastDoseDate: dose1Date,
        doseCount: 1,
        intervalRuleDescription:
            '2-dose series for adults age 50 and older (2–6 months apart).',
        clinicalRationale:
            'Dose 2 is overdue (> 6 months since Dose 1). ACIP recommends completing the second dose as soon as possible without restarting.',
        matchedRecords: records,
      );
    }
  }

  static ImmunizationForecastEntry _evaluatePneumococcal(
    List<HealthRecord> records,
    DateTime today,
    int? patientAge,
  ) {
    const series = VaccineSeries.pneumococcal;
    if (patientAge != null && patientAge < 65) {
      return ImmunizationForecastEntry(
        series: series,
        seriesName: 'Pneumococcal (Pneumonia)',
        status: ImmunizationForecastStatus.notYetRecommended,
        doseCount: records.length,
        intervalRuleDescription:
            'Routinely recommended for adults age 65 and older.',
        clinicalRationale:
            'Routine general population recommendation begins at age 65 (current approx. age: $patientAge).',
        matchedRecords: records,
      );
    }

    if (records.isEmpty) {
      return const ImmunizationForecastEntry(
        series: series,
        seriesName: 'Pneumococcal (Pneumonia)',
        status: ImmunizationForecastStatus.recommendedByAge,
        doseCount: 0,
        intervalRuleDescription:
            'Routinely recommended for adults age 65 and older.',
        clinicalRationale:
            'CDC recommends pneumococcal conjugate vaccination (e.g. PCV20 or PCV15 followed by PPSV23) for all adults age 65 and older.',
      );
    }

    return ImmunizationForecastEntry(
      series: series,
      seriesName: 'Pneumococcal (Pneumonia)',
      status: ImmunizationForecastStatus.completed,
      lastDoseDate: records.first.recordedAt,
      doseCount: records.length,
      intervalRuleDescription:
          'Routinely recommended for adults age 65 and older.',
      clinicalRationale:
          'Pneumococcal vaccination on record. Discuss conjugate completion with your clinician.',
      matchedRecords: records,
    );
  }

  static ImmunizationForecastEntry _evaluateHepatitisB(
    List<HealthRecord> records,
    DateTime today,
    int? patientAge,
  ) {
    const series = VaccineSeries.hepatitisB;
    if (records.length >= 2) {
      return ImmunizationForecastEntry(
        series: series,
        seriesName: 'Hepatitis B',
        status: ImmunizationForecastStatus.completed,
        lastDoseDate: records.first.recordedAt,
        doseCount: records.length,
        intervalRuleDescription:
            '2- or 3-dose series recommended for adults age 19 through 59.',
        clinicalRationale:
            'Complete Hepatitis B series on record (${records.length} doses). Durable immunity.',
        matchedRecords: records,
      );
    }

    if (records.isEmpty) {
      if (patientAge != null && patientAge > 59) {
        return const ImmunizationForecastEntry(
          series: series,
          seriesName: 'Hepatitis B',
          status: ImmunizationForecastStatus.notYetRecommended,
          doseCount: 0,
          intervalRuleDescription:
              '2- or 3-dose series recommended for adults age 19 through 59.',
          clinicalRationale:
              'Routinely recommended through age 59, or age 60+ with risk factors.',
        );
      }
      return const ImmunizationForecastEntry(
        series: series,
        seriesName: 'Hepatitis B',
        status: ImmunizationForecastStatus.recommendedByAge,
        doseCount: 0,
        intervalRuleDescription:
            '2- or 3-dose series recommended for adults age 19 through 59.',
        clinicalRationale:
            'Routinely recommended by CDC for all adults aged 19 through 59.',
      );
    }

    // 1 dose recorded
    return ImmunizationForecastEntry(
      series: series,
      seriesName: 'Hepatitis B',
      status: ImmunizationForecastStatus.dueSoon,
      lastDoseDate: records.first.recordedAt,
      doseCount: 1,
      intervalRuleDescription:
          '2- or 3-dose series recommended for adults age 19 through 59.',
      clinicalRationale:
          'Dose 1 recorded. Subsequent series doses recommended to establish protection.',
      matchedRecords: records,
    );
  }

  static ImmunizationForecastEntry _evaluateHpv(
    List<HealthRecord> records,
    DateTime today,
    int? patientAge,
  ) {
    const series = VaccineSeries.hpv;
    final isComplete = records.length >= 2;
    return ImmunizationForecastEntry(
      series: series,
      seriesName: 'Human Papillomavirus (HPV)',
      status: isComplete
          ? ImmunizationForecastStatus.completed
          : (patientAge != null && patientAge > 26
                ? ImmunizationForecastStatus.notYetRecommended
                : ImmunizationForecastStatus.upToDate),
      lastDoseDate: records.first.recordedAt,
      doseCount: records.length,
      intervalRuleDescription:
          'Recommended through age 26 (clinical decision-making ages 27–45).',
      clinicalRationale: '${records.length} dose(s) recorded on file.',
      matchedRecords: records,
    );
  }

  static ImmunizationForecastEntry _evaluateMmr(
    List<HealthRecord> records,
    DateTime today,
  ) {
    const series = VaccineSeries.mmr;
    return ImmunizationForecastEntry(
      series: series,
      seriesName: 'Measles, Mumps, Rubella (MMR)',
      status: records.length >= 2
          ? ImmunizationForecastStatus.completed
          : ImmunizationForecastStatus.upToDate,
      lastDoseDate: records.first.recordedAt,
      doseCount: records.length,
      intervalRuleDescription: '1 or 2 doses for adults born in 1957 or later.',
      clinicalRationale: '${records.length} dose(s) recorded on file.',
      matchedRecords: records,
    );
  }

  static ImmunizationForecastEntry _evaluateVaricella(
    List<HealthRecord> records,
    DateTime today,
  ) {
    const series = VaccineSeries.varicella;
    return ImmunizationForecastEntry(
      series: series,
      seriesName: 'Varicella (Chickenpox)',
      status: records.length >= 2
          ? ImmunizationForecastStatus.completed
          : ImmunizationForecastStatus.upToDate,
      lastDoseDate: records.first.recordedAt,
      doseCount: records.length,
      intervalRuleDescription:
          '2 doses (4–8 weeks apart) for adults without immunity.',
      clinicalRationale: '${records.length} dose(s) recorded on file.',
      matchedRecords: records,
    );
  }
}
