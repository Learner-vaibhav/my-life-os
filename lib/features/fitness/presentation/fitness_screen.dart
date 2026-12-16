import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/theme/app_colors.dart';

class FitnessScreen extends ConsumerStatefulWidget {
  const FitnessScreen({super.key});

  @override
  ConsumerState<FitnessScreen> createState() => _FitnessScreenState();
}

class _FitnessScreenState extends ConsumerState<FitnessScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final todayStr = AppDatabase.dateKey(DateTime.now());

    return Column(
      children: [
        Material(
          color: Theme.of(context).colorScheme.surface,
          child: TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Fitness & Sleep Tracker'),
              Tab(text: 'Gaming & Leisure Balance'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _FitnessAndSleepTab(db: db, todayStr: todayStr),
              _LeisureBalanceTab(db: db, todayStr: todayStr),
            ],
          ),
        ),
      ],
    );
  }
}

class _FitnessAndSleepTab extends StatelessWidget {
  const _FitnessAndSleepTab({required this.db, required this.todayStr});

  final AppDatabase db;
  final String todayStr;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<FitnessLog>>(
      stream: db.watchFitnessLogs(),
      builder: (context, fitSnap) {
        final fitLogs = fitSnap.data ?? [];
        return StreamBuilder<List<SleepLog>>(
          stream: db.watchSleepLogs(),
          builder: (context, slpSnap) {
            final sleepLogs = slpSnap.data ?? [];
            final weekWalkMins = fitLogs.take(7).fold<int>(0, (s, e) => s + e.walkingMinutes);
            final weekExMins = fitLogs.take(7).fold<int>(0, (s, e) => s + e.exerciseMinutes);

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () => _showLogFitnessDialog(context, db, todayStr),
                      icon: const Icon(Icons.directions_walk),
                      label: const Text('Log Walking & Exercise'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _showLogSleepDialog(context, db, todayStr),
                      icon: const Icon(Icons.bedtime_outlined),
                      label: const Text('Log Sleep & Power Nap'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      fitLogs.isEmpty
                          ? 'Insufficient recorded fitness data to compute weekly averages. Log your walking or exercise sessions above.'
                          : 'Recent 7 Logged Sessions: $weekWalkMins mins walking • $weekExMins mins exercise.',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text('Activity History', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                ...fitLogs.map(
                  (f) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        title: Text(
                          '${f.logDate} • Walk: ${f.walkingMinutes}m (${f.walkingDistanceKm} km) • Exercise: ${f.exerciseMinutes}m',
                        ),
                        subtitle: Text('${f.workoutType} ${f.notes}'),
                        trailing: Icon(
                          f.completed ? Icons.check_circle : Icons.pending_outlined,
                          color: AppColors.fitnessWellness,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text('Sleep & Power Nap History', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                ...sleepLogs.map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        title: Text(
                          '${s.logDate} • Overnight: ${(s.overnightSleepMinutes / 60).toStringAsFixed(1)}h • Power Nap: ${s.powerNapMinutes}m',
                        ),
                        subtitle: Text('Quality: ${s.sleepQualityRating}/5 • ${s.notes}'),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showLogFitnessDialog(
    BuildContext context,
    AppDatabase db,
    String dateStr,
  ) async {
    final walkMinsCtrl = TextEditingController(text: '30');
    final walkKmCtrl = TextEditingController(text: '2.5');
    final exMinsCtrl = TextEditingController(text: '30');
    final typeCtrl = TextEditingController(text: 'Morning Walk + Bodyweight');
    var completed = true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Log Walking & Exercise'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: walkMinsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Walking Minutes'),
              ),
              TextField(
                controller: walkKmCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Walking Distance (km)'),
              ),
              TextField(
                controller: exMinsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Exercise Minutes'),
              ),
              TextField(
                controller: typeCtrl,
                decoration: const InputDecoration(labelText: 'Workout Type'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Daily fitness target completed'),
                value: completed,
                onChanged: (v) => setDialogState(() => completed = v ?? true),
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
                await db.logFitness(
                  logDate: dateStr,
                  walkingMinutes: int.tryParse(walkMinsCtrl.text) ?? 0,
                  walkingDistanceKm: double.tryParse(walkKmCtrl.text) ?? 0.0,
                  exerciseMinutes: int.tryParse(exMinsCtrl.text) ?? 0,
                  workoutType: typeCtrl.text.trim(),
                  completed: completed,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showLogSleepDialog(
    BuildContext context,
    AppDatabase db,
    String dateStr,
  ) async {
    final overnightCtrl = TextEditingController(text: '300');
    final napCtrl = TextEditingController(text: '25');
    var rating = 3;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Log Sleep & Power Nap'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: overnightCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Overnight Sleep (Minutes, e.g. 300 = 5h)',
                ),
              ),
              TextField(
                controller: napCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Power Nap (Minutes)'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                value: rating,
                decoration: const InputDecoration(labelText: 'Sleep Quality (1-5)'),
                items: [1, 2, 3, 4, 5]
                    .map((r) => DropdownMenuItem(value: r, child: Text('$r / 5')))
                    .toList(),
                onChanged: (v) => setDialogState(() => rating = v ?? 3),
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
                await db.logSleep(
                  logDate: dateStr,
                  overnightSleepMinutes: int.tryParse(overnightCtrl.text) ?? 0,
                  powerNapMinutes: int.tryParse(napCtrl.text) ?? 0,
                  sleepQualityRating: rating,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeisureBalanceTab extends StatelessWidget {
  const _LeisureBalanceTab({required this.db, required this.todayStr});

  final AppDatabase db;
  final String todayStr;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<LeisureLog>>(
      stream: db.watchLeisureLogs(),
      builder: (context, snapshot) {
        final logs = snapshot.data ?? [];
        final todayLogs = logs.where((l) => l.logDate == todayStr).toList();
        final todayActual =
            todayLogs.fold<int>(0, (s, l) => s + l.actualMinutes);
        final todayLimit = todayLogs.isEmpty ? 90 : todayLogs.first.dailyLimitMinutes;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Balanced Gaming & Leisure ($todayActual / $todayLimit mins today)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _showLogLeisureDialog(context, db, todayStr),
                  icon: const Icon(Icons.sports_esports_outlined),
                  label: const Text('Log Session'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: todayLimit == 0
                  ? 0
                  : (todayActual / todayLimit).clamp(0.0, 1.0),
              minHeight: 8,
              color: todayActual > todayLimit
                  ? AppColors.tradingLoss
                  : AppColors.leisureBalance,
            ),
            const SizedBox(height: 14),
            ...logs.map(
              (l) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    title: Text('${l.logDate} • ${l.activityName}'),
                    subtitle: Text(
                      'Planned: ${l.plannedMinutes}m • Actual: ${l.actualMinutes}m • Daily Limit: ${l.dailyLimitMinutes}m',
                    ),
                    trailing: Text(
                      l.actualMinutes <= l.dailyLimitMinutes
                          ? 'Within Limit'
                          : '+${l.actualMinutes - l.dailyLimitMinutes}m Over',
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showLogLeisureDialog(
    BuildContext context,
    AppDatabase db,
    String dateStr,
  ) async {
    final activityCtrl = TextEditingController(text: 'Gaming Session');
    final plannedCtrl = TextEditingController(text: '60');
    final actualCtrl = TextEditingController(text: '45');
    final limitCtrl = TextEditingController(text: '90');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Record Gaming / Leisure Session'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: activityCtrl,
              decoration: const InputDecoration(labelText: 'Activity'),
            ),
            TextField(
              controller: plannedCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Planned Duration (mins)'),
            ),
            TextField(
              controller: actualCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Actual Duration (mins)'),
            ),
            TextField(
              controller: limitCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Daily Limit (mins)'),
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
              await db.logLeisure(
                logDate: dateStr,
                activityName: activityCtrl.text.trim(),
                plannedMinutes: int.tryParse(plannedCtrl.text) ?? 60,
                actualMinutes: int.tryParse(actualCtrl.text) ?? 0,
                dailyLimitMinutes: int.tryParse(limitCtrl.text) ?? 90,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
