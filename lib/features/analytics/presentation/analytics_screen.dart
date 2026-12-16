import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  int _daysFilter = 7; // 1 = Daily, 7 = Weekly, 30 = Monthly

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);

    return FutureBuilder<AnalyticsPeriodReport>(
      future: db.buildAnalyticsReport(_daysFilter),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final r = snapshot.data!;
        final taskPct =
            r.totalTasks == 0 ? 0.0 : (r.completedTasks / r.totalTasks) * 100.0;
        final totalStudyHours = (r.civilStudyMinutes + r.govStudyMinutes) / 60.0;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                Text(
                  'Analytics & Reports (Actual Recorded Data Only)',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 1, label: Text('Daily (1d)')),
                    ButtonSegment(value: 7, label: Text('Weekly (7d)')),
                    ButtonSegment(value: 30, label: Text('Monthly (30d)')),
                  ],
                  selected: {_daysFilter},
                  onSelectionChanged: (s) =>
                      setState(() => _daysFilter = s.first),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _AnalyticsKpi(
                  label: 'Task Completion',
                  value: '${taskPct.toStringAsFixed(1)}%',
                  sub: '${r.completedTasks}/${r.totalTasks} tasks',
                ),
                _AnalyticsKpi(
                  label: 'Total Study Hours',
                  value: '${totalStudyHours.toStringAsFixed(1)}h',
                  sub:
                      'Civil ${(r.civilStudyMinutes / 60).toStringAsFixed(1)}h • Gov ${(r.govStudyMinutes / 60).toStringAsFixed(1)}h',
                ),
                _AnalyticsKpi(
                  label: 'Trading Work',
                  value: '${r.tradingActionsCount}',
                  sub: 'Trades + valid analyses',
                ),
                _AnalyticsKpi(
                  label: 'Fitness & Walk',
                  value: '${r.exerciseMinutes + r.walkingMinutes}m',
                  sub: 'Ex ${r.exerciseMinutes}m • Walk ${r.walkingMinutes}m',
                ),
                _AnalyticsKpi(
                  label: 'Leisure Time',
                  value: '${r.leisureActualMinutes}m',
                  sub: 'Recorded actual leisure',
                ),
                _AnalyticsKpi(
                  label: 'Habit Check-ins',
                  value: '${r.habitCheckins}',
                  sub: 'Manual habit completions',
                ),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Study Hours Trend',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 220,
                      child: BarChart(
                        BarChartData(
                          barGroups: r.dailyStudyTrend
                              .asMap()
                              .entries
                              .map(
                                (e) => BarChartGroupData(
                                  x: e.key,
                                  barRods: [
                                    BarChartRodData(
                                      toY: e.value.hours,
                                      color: AppColors.civilStudy,
                                      width: _daysFilter == 30 ? 6 : 16,
                                    ),
                                  ],
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daily Task Completion Rate (%)',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 220,
                      child: LineChart(
                        LineChartData(
                          minY: 0,
                          maxY: 100,
                          lineBarsData: [
                            LineChartBarData(
                              spots: r.dailyTaskRateTrend
                                  .asMap()
                                  .entries
                                  .map((e) => FlSpot(
                                      e.key.toDouble(), e.value.percent))
                                  .toList(),
                              color: AppColors.fitnessWellness,
                              barWidth: 2.5,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AnalyticsKpi extends StatelessWidget {
  const _AnalyticsKpi({
    required this.label,
    required this.value,
    required this.sub,
  });

  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 205,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 6),
              Text(
                value,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.merge(AppTypography.tabularMetric),
              ),
              const SizedBox(height: 4),
              Text(sub, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
