import 'package:flutter/material.dart';

import '../models/health_record.dart';

/// Standard severity levels for clinical symptoms.
enum SymptomSeverity {
  mild('Mild', 1, Color(0xFF00796B)),
  moderate('Moderate', 2, Color(0xFFD97706)),
  severe('Severe', 3, Color(0xFFDC2626));

  const SymptomSeverity(this.label, this.level, this.color);
  final String label;
  final int level;
  final Color color;

  static SymptomSeverity fromString(String? raw) {
    if (raw == null) return SymptomSeverity.moderate;
    final clean = raw.toLowerCase().trim();
    if (clean.contains('mild') || clean == '1') return SymptomSeverity.mild;
    if (clean.contains('severe') || clean == '3') return SymptomSeverity.severe;
    return SymptomSeverity.moderate;
  }
}

/// Standard anatomical or physiologic symptom system categories.
enum SymptomCategory {
  cardiorespiratory('Cardiorespiratory', Icons.air),
  neurological('Neurological', Icons.psychology),
  gastrointestinal('Gastrointestinal', Icons.fastfood_outlined),
  pain('Pain & Musculoskeletal', Icons.healing),
  general('General & Systemic', Icons.sentiment_dissatisfied);

  const SymptomCategory(this.label, this.icon);
  final String label;
  final IconData icon;

  static SymptomCategory fromString(String? raw) {
    if (raw == null) return SymptomCategory.general;
    final clean = raw.toLowerCase().trim();
    if (clean.contains('cardio') || clean.contains('respir')) {
      return SymptomCategory.cardiorespiratory;
    }
    if (clean.contains('neuro') || clean.contains('head')) {
      return SymptomCategory.neurological;
    }
    if (clean.contains('gastro') ||
        clean.contains('stomach') ||
        clean.contains('digest')) {
      return SymptomCategory.gastrointestinal;
    }
    if (clean.contains('pain') ||
        clean.contains('muscle') ||
        clean.contains('joint')) {
      return SymptomCategory.pain;
    }
    return SymptomCategory.general;
  }
}

/// Standard functional disability / activity limitation levels during a symptom episode.
enum FunctionalDisabilityLevel {
  none('None', 'No activity limitation', 0),
  mild('Mild', 'Mild limitation; continued routine activities', 1),
  moderate('Moderate', 'Activities limited or modified', 2),
  severe('Severe', 'Bedridden or missed work / school', 3);

  const FunctionalDisabilityLevel(this.label, this.description, this.level);
  final String label;
  final String description;
  final int level;

  bool get hasLimitation => this != FunctionalDisabilityLevel.none;

  static FunctionalDisabilityLevel fromString(String? raw) {
    if (raw == null) return FunctionalDisabilityLevel.none;
    final clean = raw.toLowerCase().trim();
    if (clean.contains('severe') ||
        clean.contains('bed') ||
        clean.contains('missed') ||
        clean == '3') {
      return FunctionalDisabilityLevel.severe;
    }
    if (clean.contains('moderate') ||
        clean.contains('limited') ||
        clean == '2') {
      return FunctionalDisabilityLevel.moderate;
    }
    if (clean.contains('mild') || clean == '1') {
      return FunctionalDisabilityLevel.mild;
    }
    return FunctionalDisabilityLevel.none;
  }
}

/// Structured details for a patient-reported or platform-ingested symptom record.
class SymptomDetails {
  const SymptomDetails({
    required this.name,
    required this.severity,
    this.category = SymptomCategory.general,
    this.notes,
    this.onsetAt,
    this.resolvedAt,
    this.peakNumericSeverity,
    this.functionalDisability = FunctionalDisabilityLevel.none,
    this.rescueMedications = const <String>[],
  });

  static const sourceDataKey = 'symptomDetails';

  final String name;
  final SymptomSeverity severity;
  final SymptomCategory category;
  final String? notes;
  final DateTime? onsetAt;
  final DateTime? resolvedAt;
  final int? peakNumericSeverity;
  final FunctionalDisabilityLevel functionalDisability;
  final List<String> rescueMedications;

  /// Duration between [onsetAt] and [resolvedAt] when both are present and valid.
  Duration? get duration {
    if (onsetAt == null || resolvedAt == null) return null;
    final diff = resolvedAt!.difference(onsetAt!);
    return diff.isNegative ? null : diff;
  }

  /// Human-readable duration string (e.g. "4h 30m", "2d 3h"), or null if ongoing/point-in-time.
  String? get formattedDuration {
    final d = duration;
    if (d == null) return null;
    if (d.inDays >= 1) {
      final remHours = d.inHours % 24;
      return remHours > 0 ? '${d.inDays}d ${remHours}h' : '${d.inDays}d';
    }
    if (d.inHours >= 1) {
      final remMins = d.inMinutes % 60;
      return remMins > 0 ? '${d.inHours}h ${remMins}m' : '${d.inHours}h';
    }
    return '${d.inMinutes}m';
  }

  /// Whether this episode spans multiple calendar days in local time.
  bool get isMultiDay {
    if (onsetAt == null || resolvedAt == null) return false;
    final startDay = DateUtils.dateOnly(onsetAt!.toLocal());
    final endDay = DateUtils.dateOnly(resolvedAt!.toLocal());
    return endDay.isAfter(startDay);
  }

  Map<String, Object?> toJson() => {
    'name': name,
    'severity': severity.name,
    'category': category.name,
    if (notes != null && notes!.isNotEmpty) 'notes': notes,
    if (onsetAt != null) 'onsetAt': onsetAt!.toUtc().toIso8601String(),
    if (resolvedAt != null) 'resolvedAt': resolvedAt!.toUtc().toIso8601String(),
    if (peakNumericSeverity != null) 'peakNumericSeverity': peakNumericSeverity,
    if (functionalDisability != FunctionalDisabilityLevel.none)
      'functionalDisability': functionalDisability.name,
    if (rescueMedications.isNotEmpty) 'rescueMedications': rescueMedications,
  };

  factory SymptomDetails.fromRecord(HealthRecord record) {
    final raw = record.sourceData?[sourceDataKey];
    if (raw is Map) {
      final parsedOnset =
          DateTime.tryParse(raw['onsetAt']?.toString() ?? '') ??
          record.recordedAt;
      final parsedResolved = DateTime.tryParse(
        raw['resolvedAt']?.toString() ?? '',
      );
      final rawPeak = raw['peakNumericSeverity'];
      final parsedPeak = rawPeak is num
          ? rawPeak.toInt().clamp(0, 10)
          : int.tryParse(rawPeak?.toString() ?? '')?.clamp(0, 10);
      final rawMeds = raw['rescueMedications'];
      final parsedMeds = rawMeds is List
          ? rawMeds
                .map((e) => e?.toString().trim() ?? '')
                .where((e) => e.isNotEmpty)
                .toList(growable: false)
          : const <String>[];

      return SymptomDetails(
        name: raw['name']?.toString() ?? record.name,
        severity: SymptomSeverity.fromString(
          raw['severity']?.toString() ?? record.value,
        ),
        category: SymptomCategory.fromString(raw['category']?.toString()),
        notes: raw['notes']?.toString() ?? record.notes,
        onsetAt: parsedOnset,
        resolvedAt: parsedResolved,
        peakNumericSeverity: parsedPeak,
        functionalDisability: FunctionalDisabilityLevel.fromString(
          raw['functionalDisability']?.toString(),
        ),
        rescueMedications: parsedMeds,
      );
    }

    return SymptomDetails(
      name: record.name,
      severity: SymptomSeverity.fromString(record.value),
      category: SymptomCategory.fromString(record.name),
      notes: record.notes,
      onsetAt: record.recordedAt,
    );
  }

  Map<String, Object?> withSourceData(Map<String, Object?>? sourceData) => {
    ...?sourceData,
    sourceDataKey: toJson(),
  };
}

/// A symptom event positioned within a trend chart's time window.
class SymptomChartEvent {
  const SymptomChartEvent({
    required this.record,
    required this.date,
    required this.name,
    required this.severity,
    this.notes,
  });

  final HealthRecord record;
  final DateTime date;
  final String name;
  final SymptomSeverity severity;
  final String? notes;

  /// Extracts chronological symptom records within the inclusive range `[start, end]`.
  static List<SymptomChartEvent> extractEvents(
    List<HealthRecord> records, {
    required DateTime start,
    required DateTime end,
  }) {
    final events = <SymptomChartEvent>[];
    final startMs = start.millisecondsSinceEpoch;
    final endMs = end.millisecondsSinceEpoch;

    for (final record in records) {
      if (record.category != RecordCategory.symptom) continue;

      final recordedMs = record.recordedAt.millisecondsSinceEpoch;
      if (recordedMs >= startMs && recordedMs <= endMs) {
        final details = SymptomDetails.fromRecord(record);
        events.add(
          SymptomChartEvent(
            record: record,
            date: record.recordedAt,
            name: details.name,
            severity: details.severity,
            notes: details.notes,
          ),
        );
      }
    }

    events.sort((a, b) => a.date.compareTo(b.date));
    return events;
  }
}

/// A resolved symptom episode paired with its underlying [HealthRecord].
class SymptomEpisodeEntry {
  const SymptomEpisodeEntry({
    required this.record,
    required this.details,
    required this.onset,
    this.resolvedAt,
  });

  final HealthRecord record;
  final SymptomDetails details;
  final DateTime onset;
  final DateTime? resolvedAt;

  DateTime get onsetLocalDay => DateUtils.dateOnly(onset.toLocal());

  DateTime get effectiveEndLocalDay {
    final end = resolvedAt ?? onset;
    final endDay = DateUtils.dateOnly(end.toLocal());
    return endDay.isBefore(onsetLocalDay) ? onsetLocalDay : endDay;
  }
}

/// Aggregated symptom flare summary for a single calendar day.
class SymptomEpisodeBurdenDay {
  const SymptomEpisodeBurdenDay({
    required this.date,
    required this.episodes,
    this.peakSeverity,
    this.maxDisability = FunctionalDisabilityLevel.none,
  });

  final DateTime date;
  final List<SymptomEpisodeEntry> episodes;
  final SymptomSeverity? peakSeverity;
  final FunctionalDisabilityLevel maxDisability;

  bool get hasEpisodes => episodes.isNotEmpty;
  int get episodeCount => episodes.length;
  bool get hasActivityLimitation => maxDisability.hasLimitation;
}

/// Aggregated monthly or date-range symptom flare & functional burden metrics.
class SymptomBurdenSummary {
  const SymptomBurdenSummary({
    required this.start,
    required this.end,
    required this.totalEpisodeDays,
    required this.severeDays,
    required this.activityLimitationDays,
    required this.totalEpisodes,
    required this.rescueMedicationCounts,
    required this.episodes,
  });

  final DateTime start;
  final DateTime end;
  final int totalEpisodeDays;
  final int severeDays;
  final int activityLimitationDays;
  final int totalEpisodes;
  final Map<String, int> rescueMedicationCounts;
  final List<SymptomEpisodeEntry> episodes;

  int get totalRescueMedicationUses =>
      rescueMedicationCounts.values.fold(0, (sum, count) => sum + count);
}

/// Monthly calendar layout + burden summary for the heatmap view.
class SymptomMonthlyCalendarData {
  const SymptomMonthlyCalendarData({
    required this.year,
    required this.month,
    required this.firstWeekdayOffset,
    required this.days,
    required this.summary,
  });

  final int year;
  final int month;
  final int firstWeekdayOffset;
  final List<SymptomEpisodeBurdenDay> days;
  final SymptomBurdenSummary summary;
}

/// Computes day-by-day calendar heatmaps and aggregated burden metrics from [HealthRecord]s.
class SymptomBurdenCalculator {
  const SymptomBurdenCalculator._();

  static List<SymptomEpisodeEntry> extractEpisodes(List<HealthRecord> records) {
    final episodes = <SymptomEpisodeEntry>[];
    for (final record in records) {
      if (record.category != RecordCategory.symptom) continue;
      final details = SymptomDetails.fromRecord(record);
      final onset = details.onsetAt ?? record.recordedAt;
      final resolved = details.resolvedAt;
      episodes.add(
        SymptomEpisodeEntry(
          record: record,
          details: details,
          onset: onset,
          resolvedAt: resolved,
        ),
      );
    }
    episodes.sort((a, b) => b.onset.compareTo(a.onset));
    return episodes;
  }

  static SymptomMonthlyCalendarData buildMonthCalendar(
    List<HealthRecord> records, {
    required int year,
    required int month,
  }) {
    final monthStart = DateTime(year, month, 1);
    final daysInMonth = DateUtils.getDaysInMonth(year, month);
    final monthEnd = DateTime(year, month, daysInMonth);
    final firstWeekdayOffset = monthStart.weekday % 7;

    final episodesByDay = <DateTime, List<SymptomEpisodeEntry>>{};
    final monthEpisodes = <SymptomEpisodeEntry>[];
    final rescueCounts = <String, int>{};

    for (final episode in extractEpisodes(records)) {
      final startDay = episode.onsetLocalDay;
      final endDay = episode.effectiveEndLocalDay;

      if (endDay.isBefore(monthStart) || startDay.isAfter(monthEnd)) {
        continue;
      }

      monthEpisodes.add(episode);
      for (final med in episode.details.rescueMedications) {
        final trimmed = med.trim();
        if (trimmed.isNotEmpty) {
          rescueCounts[trimmed] = (rescueCounts[trimmed] ?? 0) + 1;
        }
      }

      var cursor = startDay.isBefore(monthStart) ? monthStart : startDay;
      final last = endDay.isAfter(monthEnd) ? monthEnd : endDay;
      while (!cursor.isAfter(last)) {
        episodesByDay.putIfAbsent(cursor, () => []).add(episode);
        cursor = DateTime(cursor.year, cursor.month, cursor.day + 1);
      }
    }

    final days = <SymptomEpisodeBurdenDay>[];
    var totalEpisodeDays = 0;
    var severeDays = 0;
    var activityLimitationDays = 0;

    for (var day = 1; day <= daysInMonth; day++) {
      final date = DateTime(year, month, day);
      final dayEpisodes = episodesByDay[date] ?? const <SymptomEpisodeEntry>[];

      SymptomSeverity? peakSeverity;
      var maxDisability = FunctionalDisabilityLevel.none;
      for (final ep in dayEpisodes) {
        if (peakSeverity == null ||
            ep.details.severity.level > peakSeverity.level) {
          peakSeverity = ep.details.severity;
        }
        if (ep.details.functionalDisability.level > maxDisability.level) {
          maxDisability = ep.details.functionalDisability;
        }
      }

      if (dayEpisodes.isNotEmpty) {
        totalEpisodeDays++;
        if (peakSeverity == SymptomSeverity.severe) {
          severeDays++;
        }
        if (maxDisability.hasLimitation) {
          activityLimitationDays++;
        }
      }

      days.add(
        SymptomEpisodeBurdenDay(
          date: date,
          episodes: dayEpisodes,
          peakSeverity: peakSeverity,
          maxDisability: maxDisability,
        ),
      );
    }

    return SymptomMonthlyCalendarData(
      year: year,
      month: month,
      firstWeekdayOffset: firstWeekdayOffset,
      days: days,
      summary: SymptomBurdenSummary(
        start: monthStart,
        end: monthEnd,
        totalEpisodeDays: totalEpisodeDays,
        severeDays: severeDays,
        activityLimitationDays: activityLimitationDays,
        totalEpisodes: monthEpisodes.length,
        rescueMedicationCounts: rescueCounts,
        episodes: monthEpisodes,
      ),
    );
  }

  static SymptomBurdenSummary summarizeRange(
    List<HealthRecord> records, {
    required DateTime start,
    required DateTime end,
  }) {
    final rangeStart = DateUtils.dateOnly(start.toLocal());
    final rangeEnd = DateUtils.dateOnly(end.toLocal());

    final episodeDays = <DateTime>{};
    final severeDaySet = <DateTime>{};
    final limitedDaySet = <DateTime>{};
    final matchingEpisodes = <SymptomEpisodeEntry>[];
    final rescueCounts = <String, int>{};

    for (final episode in extractEpisodes(records)) {
      final startDay = episode.onsetLocalDay;
      final endDay = episode.effectiveEndLocalDay;

      if (endDay.isBefore(rangeStart) || startDay.isAfter(rangeEnd)) {
        continue;
      }

      matchingEpisodes.add(episode);
      for (final med in episode.details.rescueMedications) {
        final trimmed = med.trim();
        if (trimmed.isNotEmpty) {
          rescueCounts[trimmed] = (rescueCounts[trimmed] ?? 0) + 1;
        }
      }

      var cursor = startDay.isBefore(rangeStart) ? rangeStart : startDay;
      final last = endDay.isAfter(rangeEnd) ? rangeEnd : endDay;
      while (!cursor.isAfter(last)) {
        episodeDays.add(cursor);
        if (episode.details.severity == SymptomSeverity.severe) {
          severeDaySet.add(cursor);
        }
        if (episode.details.functionalDisability.hasLimitation) {
          limitedDaySet.add(cursor);
        }
        cursor = DateTime(cursor.year, cursor.month, cursor.day + 1);
      }
    }

    return SymptomBurdenSummary(
      start: rangeStart,
      end: rangeEnd,
      totalEpisodeDays: episodeDays.length,
      severeDays: severeDaySet.length,
      activityLimitationDays: limitedDaySet.length,
      totalEpisodes: matchingEpisodes.length,
      rescueMedicationCounts: rescueCounts,
      episodes: matchingEpisodes,
    );
  }
}
