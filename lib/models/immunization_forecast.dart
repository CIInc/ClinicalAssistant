import 'package:flutter/material.dart';

import 'health_record.dart';

/// Target vaccine series recognized by CDC ACIP adult immunization guidelines.
enum VaccineSeries {
  covid19(
    'COVID-19',
    'COVID-19 Updated Booster',
    'Annual updated booster recommended for all adults.',
    Icons.coronavirus_outlined,
  ),
  influenza(
    'Influenza',
    'Influenza (Seasonal Flu)',
    'Annual seasonal influenza vaccination recommended every autumn.',
    Icons.ac_unit_outlined,
  ),
  tdap(
    'Tdap / Td',
    'Tdap / Td (Tetanus, Diphtheria, Pertussis)',
    '1 dose Tdap, then Td or Tdap booster every 10 years.',
    Icons.healing_outlined,
  ),
  zoster(
    'Zoster',
    'Zoster (Shingles / Shingrix)',
    '2-dose series for adults age 50 and older (2–6 months apart).',
    Icons.shield_outlined,
  ),
  pneumococcal(
    'Pneumococcal',
    'Pneumococcal (Pneumonia)',
    'Routinely recommended for adults age 65 and older.',
    Icons.air_outlined,
  ),
  hepatitisB(
    'Hepatitis B',
    'Hepatitis B',
    '2- or 3-dose series recommended for adults age 19 through 59.',
    Icons.water_drop_outlined,
  ),
  hpv(
    'HPV',
    'Human Papillomavirus (HPV)',
    'Recommended for all persons through age 26 years if not adequately vaccinated.',
    Icons.favorite_border_outlined,
  ),
  mmr(
    'MMR',
    'Measles, Mumps, Rubella (MMR)',
    '1 or 2 doses for adults born in 1957 or later without presumptive immunity.',
    Icons.bubble_chart_outlined,
  ),
  varicella(
    'Varicella',
    'Varicella (Chickenpox)',
    '2-dose series for adults without evidence of immunity (4–8 weeks apart).',
    Icons.lens_outlined,
  );

  const VaccineSeries(
    this.shortLabel,
    this.displayName,
    this.guidelineSummary,
    this.icon,
  );

  final String shortLabel;
  final String displayName;
  final String guidelineSummary;
  final IconData icon;
}

/// Evaluated booster/immunization status under CDC ACIP guidelines.
enum ImmunizationForecastStatus {
  upToDate(
    'Up to date',
    'Recent vaccination on file; within recommended clinical interval.',
    Icons.check_circle_outline,
  ),
  dueSoon(
    'Due soon',
    'Booster interval approaching; discuss updating at your next encounter.',
    Icons.access_time_outlined,
  ),
  overdue(
    'Overdue',
    'Recommended booster interval has elapsed since last recorded dose.',
    Icons.warning_amber_rounded,
  ),
  recommendedByAge(
    'Recommended by age',
    'Recommended for your age bracket with no record on file.',
    Icons.elderly_outlined,
  ),
  notYetRecommended(
    'Not yet recommended',
    'Below standard routine age threshold (unless high-risk condition exists).',
    Icons.remove_circle_outline,
  ),
  completed(
    'Series complete',
    'All required series doses recorded; lifetime immunity or no routine booster.',
    Icons.verified_outlined,
  );

  const ImmunizationForecastStatus(this.label, this.description, this.icon);

  final String label;
  final String description;
  final IconData icon;

  /// Returns UI display colors for this forecast status.
  (Color foreground, Color background) getColors(ColorScheme colors) =>
      switch (this) {
        ImmunizationForecastStatus.upToDate => (
          Colors.teal.shade800,
          Colors.teal.shade50,
        ),
        ImmunizationForecastStatus.dueSoon => (
          Colors.amber.shade900,
          Colors.amber.shade50,
        ),
        ImmunizationForecastStatus.overdue => (
          Colors.deepOrange.shade800,
          Colors.deepOrange.shade50,
        ),
        ImmunizationForecastStatus.recommendedByAge => (
          Colors.indigo.shade800,
          Colors.indigo.shade50,
        ),
        ImmunizationForecastStatus.completed => (
          Colors.teal.shade900,
          Colors.teal.shade100,
        ),
        ImmunizationForecastStatus.notYetRecommended => (
          colors.onSurfaceVariant,
          colors.surfaceContainerHighest,
        ),
      };
}

/// Structured ACIP forecast evaluation result for a specific vaccine series.
class ImmunizationForecastEntry {
  const ImmunizationForecastEntry({
    required this.series,
    required this.seriesName,
    required this.status,
    this.lastDoseDate,
    required this.doseCount,
    this.nextDueDate,
    required this.intervalRuleDescription,
    required this.clinicalRationale,
    this.matchedRecords = const [],
  });

  final VaccineSeries series;
  final String seriesName;
  final ImmunizationForecastStatus status;
  final DateTime? lastDoseDate;
  final int doseCount;
  final DateTime? nextDueDate;
  final String intervalRuleDescription;
  final String clinicalRationale;
  final List<HealthRecord> matchedRecords;

  bool get isDueOrRecommended =>
      status == ImmunizationForecastStatus.overdue ||
      status == ImmunizationForecastStatus.dueSoon ||
      status == ImmunizationForecastStatus.recommendedByAge;
}
