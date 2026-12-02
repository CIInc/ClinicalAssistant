import 'package:flutter/material.dart';

import '../../models/health_record.dart';
import '../../models/symptom_details.dart';

/// Monthly calendar heatmap and aggregated burden metrics card for symptom episodes.
class SymptomBurdenHeatmapCard extends StatefulWidget {
  const SymptomBurdenHeatmapCard({
    super.key,
    required this.records,
    this.initialMonth,
    this.onEpisodeTap,
  });

  final List<HealthRecord> records;
  final DateTime? initialMonth;
  final ValueChanged<HealthRecord>? onEpisodeTap;

  @override
  State<SymptomBurdenHeatmapCard> createState() =>
      _SymptomBurdenHeatmapCardState();
}

class _SymptomBurdenHeatmapCardState extends State<SymptomBurdenHeatmapCard> {
  late DateTime _displayedMonth;
  DateTime? _selectedDay;
  bool _expanded = true;

  @override
  void initState() {
    super.initState();
    final now = widget.initialMonth ?? DateTime.now();
    _displayedMonth = DateTime(now.year, now.month, 1);
  }

  void _changeMonth(int delta) {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + delta,
        1,
      );
      _selectedDay = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final calendar = SymptomBurdenCalculator.buildMonthCalendar(
      widget.records,
      year: _displayedMonth.year,
      month: _displayedMonth.month,
    );
    final summary = calendar.summary;
    final monthLabel = MaterialLocalizations.of(
      context,
    ).formatMonthYear(_displayedMonth);
    const weekdayLabels = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

    SymptomEpisodeBurdenDay? selectedDayData;
    if (_selectedDay != null) {
      for (final day in calendar.days) {
        if (day.date == _selectedDay) {
          selectedDayData = day;
          break;
        }
      }
    }

    return Container(
      key: const ValueKey('symptom-burden-heatmap-card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.calendar_month_outlined,
                color: colors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Symptom Flare & Burden Heatmap',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Monthly episode frequency, severity, and functional impact',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const ValueKey('symptom-heatmap-toggle-btn'),
                visualDensity: VisualDensity.compact,
                icon: Icon(_expanded ? Icons.expand_less : Icons.expand_more),
                tooltip: _expanded ? 'Collapse heatmap' : 'Expand heatmap',
                onPressed: () => setState(() => _expanded = !_expanded),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _BurdenMetricTile(
                key: const ValueKey('symptom-metric-episode-days'),
                label: 'Episode Days',
                value: '${summary.totalEpisodeDays}',
                color: colors.primary,
              ),
              _BurdenMetricTile(
                key: const ValueKey('symptom-metric-severe-days'),
                label: 'Severe Days',
                value: '${summary.severeDays}',
                color: SymptomSeverity.severe.color,
              ),
              _BurdenMetricTile(
                key: const ValueKey('symptom-metric-limited-days'),
                label: 'Activity Limited',
                value: '${summary.activityLimitationDays}',
                color: SymptomSeverity.moderate.color,
              ),
              _BurdenMetricTile(
                key: const ValueKey('symptom-metric-rescue-uses'),
                label: 'Rescue Meds',
                value: '${summary.totalRescueMedicationUses}',
                color: colors.secondary,
              ),
            ],
          ),
          if (summary.rescueMedicationCounts.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: summary.rescueMedicationCounts.entries.map((entry) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.secondaryContainer.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${entry.key}: ${entry.value}×',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSecondaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          if (_expanded) ...[
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  monthLabel,
                  key: const ValueKey('symptom-heatmap-month-label'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      key: const ValueKey('symptom-heatmap-prev-month'),
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.chevron_left, size: 20),
                      tooltip: 'Previous month',
                      onPressed: () => _changeMonth(-1),
                    ),
                    IconButton(
                      key: const ValueKey('symptom-heatmap-next-month'),
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.chevron_right, size: 20),
                      tooltip: 'Next month',
                      onPressed: () => _changeMonth(1),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: weekdayLabels
                  .map(
                    (label) => Expanded(
                      child: Center(
                        child: Text(
                          label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 6),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                childAspectRatio: 1.15,
              ),
              itemCount: calendar.firstWeekdayOffset + calendar.days.length,
              itemBuilder: (ctx, index) {
                if (index < calendar.firstWeekdayOffset) {
                  return const SizedBox.shrink();
                }
                final day = calendar.days[index - calendar.firstWeekdayOffset];
                final isSelected = _selectedDay == day.date;
                return _buildDayCell(day, isSelected, theme, colors);
              },
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _LegendDot(
                  color: SymptomSeverity.mild.color.withValues(alpha: 0.24),
                  borderColor: SymptomSeverity.mild.color,
                  label: 'Mild',
                ),
                _LegendDot(
                  color: SymptomSeverity.moderate.color.withValues(alpha: 0.28),
                  borderColor: SymptomSeverity.moderate.color,
                  label: 'Moderate',
                ),
                _LegendDot(
                  color: SymptomSeverity.severe.color.withValues(alpha: 0.30),
                  borderColor: SymptomSeverity.severe.color,
                  label: 'Severe',
                ),
              ],
            ),
            if (selectedDayData != null && selectedDayData.hasEpisodes) ...[
              const SizedBox(height: 12),
              _SelectedDayEpisodesPanel(
                day: selectedDayData,
                onEpisodeTap: widget.onEpisodeTap,
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'Counts reflect user-logged symptom episodes and functional impact for clinical discussion only.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDayCell(
    SymptomEpisodeBurdenDay day,
    bool isSelected,
    ThemeData theme,
    ColorScheme colors,
  ) {
    final severity = day.peakSeverity;
    final bgColor = severity != null
        ? severity.color.withValues(alpha: 0.22)
        : colors.surface;
    final borderColor = isSelected
        ? colors.primary
        : (severity != null ? severity.color : colors.outlineVariant);
    final textColor = severity != null ? severity.color : colors.onSurface;

    return InkWell(
      key: ValueKey('symptom-heatmap-day-${day.date.day}'),
      borderRadius: BorderRadius.circular(8),
      onTap: day.hasEpisodes
          ? () {
              setState(() {
                _selectedDay = isSelected ? null : day.date;
              });
            }
          : null,
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: borderColor,
            width: isSelected ? 2 : (severity != null ? 1.2 : 0.8),
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              '${day.date.day}',
              style: theme.textTheme.labelMedium?.copyWith(
                color: textColor,
                fontWeight: day.hasEpisodes ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            if (day.episodeCount > 1)
              Positioned(
                top: 2,
                right: 4,
                child: Text(
                  '${day.episodeCount}',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                  ),
                ),
              ),
            if (day.hasActivityLimitation)
              Positioned(
                bottom: 2,
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: textColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BurdenMetricTile extends StatelessWidget {
  const _BurdenMetricTile({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.borderColor,
    required this.label,
  });

  final Color color;
  final Color borderColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: borderColor),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _SelectedDayEpisodesPanel extends StatelessWidget {
  const _SelectedDayEpisodesPanel({required this.day, this.onEpisodeTap});

  final SymptomEpisodeBurdenDay day;
  final ValueChanged<HealthRecord>? onEpisodeTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dateStr = MaterialLocalizations.of(
      context,
    ).formatMediumDate(day.date);

    return Container(
      key: const ValueKey('symptom-heatmap-selected-day-panel'),
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$dateStr (${day.episodeCount} ${day.episodeCount == 1 ? 'episode' : 'episodes'})',
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          for (final ep in day.episodes)
            InkWell(
              onTap: onEpisodeTap != null
                  ? () => onEpisodeTap!(ep.record)
                  : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: ep.details.severity.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        [
                          ep.details.name,
                          ep.details.severity.label,
                          if (ep.details.formattedDuration != null)
                            ep.details.formattedDuration!,
                          if (ep.details.functionalDisability.hasLimitation)
                            'Impact: ${ep.details.functionalDisability.label}',
                          if (ep.details.rescueMedications.isNotEmpty)
                            'Rescue: ${ep.details.rescueMedications.join(', ')}',
                        ].join(' · '),
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
