import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

class HabitsScreen extends ConsumerStatefulWidget {
  const HabitsScreen({super.key});

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  DateTime _selectedDate = DateTime.now();
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);

    return StreamBuilder<List<Habit>>(
      stream: db.watchActiveHabits(),
      builder: (context, habitsSnap) {
        final habitsList = habitsSnap.data ?? [];
        return StreamBuilder<List<HabitLog>>(
          stream: db.watchAllHabitLogs(),
          builder: (context, logsSnap) {
            final logsList = logsSnap.data ?? [];
            final statsList = db.computeHabitStatistics(habitsList, logsList);

            return Column(
              children: [
                Material(
                  color: Theme.of(context).colorScheme.surface,
                  child: TabBar(
                    controller: _tabController,
                    tabs: const [
                      Tab(text: 'Daily Check-In'),
                      Tab(text: 'Weekly Matrix'),
                      Tab(text: 'Monthly Calendar & Stats'),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _DailyHabitsView(
                        selectedDate: _selectedDate,
                        habits: habitsList,
                        logs: logsList,
                        stats: statsList,
                        onDateChanged: (d) => setState(() => _selectedDate = d),
                        onAddHabit: () => _showCreateHabitDialog(context, db),
                      ),
                      _WeeklyMatrixView(
                        habits: habitsList,
                        logs: logsList,
                      ),
                      _MonthlyCalendarStatsView(
                        focusedMonth: _focusedMonth,
                        habits: habitsList,
                        logs: logsList,
                        stats: statsList,
                        onMonthChanged: (m) => setState(() => _focusedMonth = m),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showCreateHabitDialog(BuildContext context, AppDatabase db) async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var category = 'discipline';
    var targetDays = 7;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Create Custom Habit'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Habit Name'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: const [
                  DropdownMenuItem(value: 'discipline', child: Text('Discipline')),
                  DropdownMenuItem(value: 'trading', child: Text('Trading')),
                  DropdownMenuItem(value: 'study', child: Text('Study')),
                  DropdownMenuItem(value: 'exam', child: Text('Gov Exam')),
                  DropdownMenuItem(value: 'fitness', child: Text('Fitness')),
                  DropdownMenuItem(value: 'wellness', child: Text('Wellness')),
                ],
                onChanged: (v) => setDialogState(() => category = v ?? 'discipline'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(labelText: 'Notes (Optional)'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                await db.createCustomHabit(
                  name: nameCtrl.text.trim(),
                  category: category,
                  description: descCtrl.text.trim(),
                  targetDaysPerWeek: targetDays,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Create Habit'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyHabitsView extends ConsumerWidget {
  const _DailyHabitsView({
    required this.selectedDate,
    required this.habits,
    required this.logs,
    required this.stats,
    required this.onDateChanged,
    required this.onAddHabit,
  });

  final DateTime selectedDate;
  final List<Habit> habits;
  final List<HabitLog> logs;
  final List<HabitStats> stats;
  final ValueChanged<DateTime> onDateChanged;
  final VoidCallback onAddHabit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(appDatabaseProvider);
    final dateStr = AppDatabase.dateKey(selectedDate);
    final completedIds = logs
        .where((l) => l.logDate == dateStr && l.isCompleted)
        .map((l) => l.habitId)
        .toSet();
    final pct = habits.isEmpty
        ? 0.0
        : (completedIds.length / habits.length) * 100.0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 10,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => onDateChanged(
                    selectedDate.subtract(const Duration(days: 1)),
                  ),
                ),
                Text(
                  DateFormat('EEE, d MMM yyyy').format(selectedDate),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => onDateChanged(
                    selectedDate.add(const Duration(days: 1)),
                  ),
                ),
              ],
            ),
            FilledButton.icon(
              onPressed: onAddHabit,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('New Custom Habit'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Manual Completion: ${completedIds.length}/${habits.length} (${pct.toStringAsFixed(0)}%)',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: habits.isEmpty ? 0 : completedIds.length / habits.length,
                  minHeight: 7,
                  color: AppColors.fitnessWellness,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: habits.length,
            separatorBuilder: (_, __) => const Divider(),
            itemBuilder: (context, index) {
              final h = habits[index];
              final isDone = completedIds.contains(h.id);
              final stat = stats.where((s) => s.habit.id == h.id).firstOrNull;
              return CheckboxListTile(
                value: isDone,
                onChanged: (val) => db.setHabitCompletion(
                  habitId: h.id,
                  logDate: dateStr,
                  isCompleted: val ?? false,
                ),
                title: Text(
                  h.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Current streak: ${stat?.currentStreak ?? 0}d • Best: ${stat?.longestStreak ?? 0}d • 30d: ${(stat?.completionRate30d ?? 0).toStringAsFixed(0)}%',
                ),
                secondary: h.isDefault
                    ? null
                    : IconButton(
                        tooltip: 'Archive Habit',
                        icon: const Icon(Icons.archive_outlined, size: 18),
                        onPressed: () => db.archiveHabit(h.id),
                      ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _WeeklyMatrixView extends ConsumerWidget {
  const _WeeklyMatrixView({
    required this.habits,
    required this.logs,
  });

  final List<Habit> habits;
  final List<HabitLog> logs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(appDatabaseProvider);
    final today = DateTime.now();
    final weekDays = List.generate(
      7,
      (i) => DateTime(today.year, today.month, today.day)
          .subtract(Duration(days: 6 - i)),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Card(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(12),
          child: DataTable(
            columns: [
              const DataColumn(label: Text('Habit')),
              ...weekDays.map(
                (d) => DataColumn(
                  label: Text(DateFormat('E
dd').format(d)),
                ),
              ),
            ],
            rows: habits.map((h) {
              return DataRow(
                cells: [
                  DataCell(Text(h.name)),
                  ...weekDays.map((d) {
                    final dk = AppDatabase.dateKey(d);
                    final done = logs.any(
                      (l) =>
                          l.habitId == h.id &&
                          l.logDate == dk &&
                          l.isCompleted,
                    );
                    return DataCell(
                      Checkbox(
                        value: done,
                        onChanged: (v) => db.setHabitCompletion(
                          habitId: h.id,
                          logDate: dk,
                          isCompleted: v ?? false,
                        ),
                      ),
                    );
                  }),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class _MonthlyCalendarStatsView extends StatelessWidget {
  const _MonthlyCalendarStatsView({
    required this.focusedMonth,
    required this.habits,
    required this.logs,
    required this.stats,
    required this.onMonthChanged,
  });

  final DateTime focusedMonth;
  final List<Habit> habits;
  final List<HabitLog> logs;
  final List<HabitStats> stats;
  final ValueChanged<DateTime> onMonthChanged;

  @override
  Widget build(BuildContext context) {
    final daysInMonth =
        DateTime(focusedMonth.year, focusedMonth.month + 1, 0).day;
    final dayDates = List.generate(
      daysInMonth,
      (i) => DateTime(focusedMonth.year, focusedMonth.month, i + 1),
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () => onMonthChanged(
                DateTime(focusedMonth.year, focusedMonth.month - 1),
              ),
            ),
            Text(
              DateFormat('MMMM yyyy').format(focusedMonth),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () => onMonthChanged(
                DateTime(focusedMonth.year, focusedMonth.month + 1),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: dayDates.map((d) {
                final dk = AppDatabase.dateKey(d);
                final doneCount = logs
                    .where((l) => l.logDate == dk && l.isCompleted)
                    .length;
                final ratio =
                    habits.isEmpty ? 0.0 : doneCount / habits.length;
                return Container(
                  width: 54,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: ratio > 0
                        ? AppColors.fitnessWellness
                            .withValues(alpha: (0.15 + ratio * 0.65).clamp(0.15, 0.8))
                        : Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${d.day}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '$doneCount/${habits.length}',
                        style: const TextStyle(fontSize: 10),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Habit-Specific Statistics (Last 30 Days & All-Time Streaks)',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        ...stats.map(
          (s) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: ListTile(
                title: Text(s.habit.name),
                subtitle: Text(
                  'Completed: ${s.completedCount30d}d • Missed: ${s.missedCount30d}d • Rate: ${s.completionRate30d.toStringAsFixed(1)}%',
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Current: ${s.currentStreak}d',
                      style: AppTypography.tabularMetric,
                    ),
                    Text(
                      'Longest: ${s.longestStreak}d',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
