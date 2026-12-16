import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/quick_action_sheet.dart';
import '../providers/dashboard_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nowAsync = ref.watch(liveClockProvider);
    final snapshotAsync = ref.watch(dashboardSnapshotProvider);
    final now = nowAsync.asData?.value ?? DateTime.now();

    return snapshotAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Database initialization error: $err'),
        ),
      ),
      data: (snap) {
        final resolution = resolveActiveAndNextBlocks(snap.todayBlocks, now);
        final isLowSleep = snap.showLowSleepWarnings &&
            snap.plannedOvernightSleepMinutes <
                AppConstants.warningSleepThresholdMinutes;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1360),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DashboardHeader(now: now, isFixedMode: snap.isFixedMode),
                  if (isLowSleep) ...[
                    const SizedBox(height: 14),
                    _SleepAdvisoryBanner(
                      overnightMinutes: snap.plannedOvernightSleepMinutes,
                      onAdjust: () => context.go('/schedule'),
                    ),
                  ],
                  const SizedBox(height: 16),
                  _ActiveAndNextRow(
                    resolution: resolution,
                    onToggleComplete: (block) => ref
                        .read(appDatabaseProvider)
                        .toggleScheduleBlockCompletion(
                          block.id,
                          block.status != 'completed',
                        ),
                  ),
                  const SizedBox(height: 16),
                  _ModuleSummaryGrid(snap: snap),
                  const SizedBox(height: 16),
                  _TodayTimelineCard(
                    blocks: snap.todayBlocks,
                    activeBlockId: resolution.activeBlock?.id,
                    onToggleBlock: (block) => ref
                        .read(appDatabaseProvider)
                        .toggleScheduleBlockCompletion(
                          block.id,
                          block.status != 'completed',
                        ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.now,
    required this.isFixedMode,
  });

  final DateTime now;
  final bool isFixedMode;

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat('EEEE, d MMMM yyyy').format(now);
    final timeLabel = DateFormat('HH:mm:ss').format(now);

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 12,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              dateLabel,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  timeLabel,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.merge(AppTypography.tabularMetric),
                ),
                const SizedBox(width: 12),
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(
                    isFixedMode ? 'Mode: Fixed Routine' : 'Mode: Flexible',
                  ),
                ),
              ],
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => context.go('/journal'),
              icon: const Icon(Icons.edit_note, size: 18),
              label: const Text('Daily Journal'),
            ),
            FilledButton.icon(
              onPressed: () => QuickActionSheet.show(context),
              icon: const Icon(Icons.bolt, size: 18),
              label: const Text('Quick Actions'),
            ),
          ],
        ),
      ],
    );
  }
}

class _SleepAdvisoryBanner extends StatelessWidget {
  const _SleepAdvisoryBanner({
    required this.overnightMinutes,
    required this.onAdjust,
  });

  final int overnightMinutes;
  final VoidCallback onAdjust;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hours = (overnightMinutes / 60).toStringAsFixed(1);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.warningBgDark : AppColors.warningBgLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark
              ? AppColors.warningBorderDark
              : AppColors.warningBorderLight,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.bedtime_outlined,
            color: isDark
                ? AppColors.warningTextDark
                : AppColors.warningTextLight,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Sleep Advisory: Current schedule allocates $hours hrs overnight sleep, below the recommended 7–8 hrs. Adjust bedtime/wake settings if needed.',
              style: TextStyle(
                color: isDark
                    ? AppColors.warningTextDark
                    : AppColors.warningTextLight,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onAdjust,
            child: const Text('Edit Sleep'),
          ),
        ],
      ),
    );
  }
}

class _ActiveAndNextRow extends StatelessWidget {
  const _ActiveAndNextRow({
    required this.resolution,
    required this.onToggleComplete,
  });

  final ActiveTaskResolution resolution;
  final ValueChanged<DailyScheduleBlock> onToggleComplete;

  @override
  Widget build(BuildContext context) {
    final active = resolution.activeBlock;
    final next = resolution.nextBlock;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 760;
        final activeCard = Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.play_circle_outline,
                      size: 18,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'CURRENT ACTIVE TASK',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (active != null) ...[
                  Text(
                    active.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
crossAxisAlignment: WrapCrossAlignment.center,
spacing: 8,
runSpacing: 8,
                    children: [
                      Text(
                        '${formatMinutesOfDay(active.startMinutes)} – ${formatMinutesOfDay(active.endMinutes)} • ${active.category.toUpperCase()}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () => onToggleComplete(active),
                        icon: Icon(
                          active.status == 'completed'
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          size: 18,
                        ),
                        label: Text(
                          active.status == 'completed'
                              ? 'Completed'
                              : 'Mark Done',
                        ),
                      ),
                    ],
                  ),
                ] else
                  const Text('No active block scheduled at this exact minute.'),
              ],
            ),
          ),
        );

        final nextCard = Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.upcoming_outlined, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      'NEXT UPCOMING TASK',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (next != null) ...[
                  Text(
                    next.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Starts at ${formatMinutesOfDay(next.startMinutes)} (${next.endMinutes - next.startMinutes} mins)',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ] else
                  const Text('No remaining scheduled activities for today.'),
              ],
            ),
          ),
        );

        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: activeCard),
              const SizedBox(width: 14),
              Expanded(child: nextCard),
            ],
          );
        }
        return Column(
          children: [
            activeCard,
            const SizedBox(height: 12),
            nextCard,
          ],
        );
      },
    );
  }
}

class _ModuleSummaryGrid extends StatelessWidget {
  const _ModuleSummaryGrid({required this.snap});

  final DashboardSnapshot snap;

  @override
  Widget build(BuildContext context) {
    final pct = (snap.dailyCompletionRatio * 100).toStringAsFixed(0);
    final cards = <Widget>[
      _StatTileCard(
        title: 'Daily Completion',
        primaryValue: '$pct%',
        subtitle:
            '${snap.completedBlocksCount} done • ${snap.pendingBlocksCount} pending',
        progress: snap.dailyCompletionRatio,
        accentColor: Theme.of(context).colorScheme.primary,
        onTap: () => context.go('/schedule'),
      ),
      _StatTileCard(
        title: 'Habit Streaks',
        primaryValue: '${snap.bestActiveStreak}d best',
        subtitle:
            '${snap.completedHabitsToday}/${snap.totalHabits} completed today',
        progress: snap.totalHabits == 0
            ? 0
            : snap.completedHabitsToday / snap.totalHabits,
        accentColor: AppColors.fitnessWellness,
        onTap: () => context.go('/habits'),
      ),
      _StatTileCard(
        title: 'Trading Lab',
        primaryValue: '${snap.completedTrades} trades',
        subtitle: snap.activeChallengeTitle != null
            ? '${snap.activeChallengeCompleted}/${snap.activeChallengeTarget} challenge • ${snap.netR.toStringAsFixed(1)}R'
            : 'Win rate ${snap.winRatePercent.toStringAsFixed(0)}% • ${snap.netR.toStringAsFixed(1)}R net',
        progress: snap.activeChallengeTarget == 0
            ? 0
            : (snap.activeChallengeCompleted / snap.activeChallengeTarget)
                .clamp(0.0, 1.0),
        accentColor: AppColors.tradingProfit,
        onTap: () => context.go('/trading'),
      ),
      _StatTileCard(
        title: 'Civil Engineering',
        primaryValue:
            '${(snap.civilCompletionRatio * 100).toStringAsFixed(0)}%',
        subtitle: snap.civilTotalTopics == 0
            ? 'No syllabus topics added yet'
            : '${snap.civilCompletedTopics}/${snap.civilTotalTopics} topics completed',
        progress: snap.civilCompletionRatio,
        accentColor: AppColors.civilStudy,
        onTap: () => context.go('/study'),
      ),
      _StatTileCard(
        title: 'Gov Exam Prep',
        primaryValue: '${(snap.govCompletionRatio * 100).toStringAsFixed(0)}%',
        subtitle: snap.govTotalTopics == 0
            ? 'Configure exam syllabus'
            : '${snap.govCompletedTopics}/${snap.govTotalTopics} topics completed',
        progress: snap.govCompletionRatio,
        accentColor: AppColors.govExam,
        onTap: () => context.go('/study'),
      ),
      _StatTileCard(
        title: 'College & Projects',
        primaryValue:
            '${snap.collegeCompletedItems}/${snap.collegeTotalItems}',
        subtitle: snap.hasTodayJournal
            ? 'Today’s journal logged'
            : 'Today’s journal pending',
        progress: snap.collegeCompletionRatio,
        accentColor: AppColors.collegeWork,
        onTap: () => context.go('/college'),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 1050
            ? 3
            : (constraints.maxWidth >= 620 ? 2 : 1);
        final itemWidth =
            (constraints.maxWidth - (cols - 1) * 12) / cols;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: cards
              .map((c) => SizedBox(width: itemWidth, child: c))
              .toList(),
        );
      },
    );
  }
}

class _StatTileCard extends StatelessWidget {
  const _StatTileCard({
    required this.title,
    required this.primaryValue,
    required this.subtitle,
    required this.progress,
    required this.accentColor,
    required this.onTap,
  });

  final String title;
  final String primaryValue;
  final String subtitle;
  final double progress;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Text(
                primaryValue,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.merge(AppTypography.tabularMetric),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  minHeight: 6,
                  color: accentColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayTimelineCard extends StatelessWidget {
  const _TodayTimelineCard({
    required this.blocks,
    required this.activeBlockId,
    required this.onToggleBlock,
  });

  final List<DailyScheduleBlock> blocks;
  final String? activeBlockId;
  final ValueChanged<DailyScheduleBlock> onToggleBlock;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Text(
                  "Today's Scheduled Activities (${blocks.length})",
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                TextButton(
                  onPressed: () => context.go('/schedule'),
                  child: const Text('Manage Schedule'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Divider(),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: blocks.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (context, index) {
                final b = blocks[index];
                final isDone = b.status == 'completed';
                final isActive = b.id == activeBlockId;
                final catColor = AppColors.categoryColor(b.category);

                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Checkbox(
                    value: isDone,
                    onChanged: (_) => onToggleBlock(b),
                  ),
                  title: Text(
                    b.title,
                    style: TextStyle(
                      decoration: isDone ? TextDecoration.lineThrough : null,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    '${formatMinutesOfDay(b.startMinutes)} – ${formatMinutesOfDay(b.endMinutes)}',
                    style: AppTypography.tabularMetric.copyWith(fontSize: 12),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: catColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      b.category.toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: catColor,
                      ),
                    ),
                  ),
                  onTap: () => onToggleBlock(b),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
