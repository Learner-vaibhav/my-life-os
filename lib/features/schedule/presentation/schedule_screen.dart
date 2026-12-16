import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/time_utils.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  DateTime _selectedDate = DateTime.now();
  bool _isFixedMode = true;
  PlatformNotificationCapabilities? _osCaps;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadModeAndPermissions();
  }

  Future<void> _loadModeAndPermissions() async {
    final db = ref.read(appDatabaseProvider);
    final mode = await db.getSetting('schedule_mode', fallback: 'fixed');
    final caps =
        await ref.read(notificationServiceProvider).checkAndRequestPermissions();
    if (!mounted) return;
    setState(() {
      _isFixedMode = mode == 'fixed';
      _osCaps = caps;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String get _dateKey => AppDatabase.dateKey(_selectedDate);

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final use24h = ref.watch(use24HourFormatProvider);

    return Column(
      children: [
        Material(
          color: Theme.of(context).colorScheme.surface,
          child: TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Daily Routine'),
              Tab(text: 'Schedule Templates'),
              Tab(text: 'Alarm & Reminder Center'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _DailyRoutineTab(
                dateKey: _dateKey,
                selectedDate: _selectedDate,
                isFixedMode: _isFixedMode,
                use24h: use24h,
                onDateChanged: (d) async {
                  await db.ensureScheduleForDate(AppDatabase.dateKey(d));
                  setState(() => _selectedDate = d);
                },
                onModeChanged: (fixed) async {
                  await db.setSetting('schedule_mode', fixed ? 'fixed' : 'flexible');
                  setState(() => _isFixedMode = fixed);
                },
              ),
              _TemplatesTab(currentDateKey: _dateKey),
              _ReminderCenterTab(osCaps: _osCaps, onRecheckOs: _loadModeAndPermissions),
            ],
          ),
        ),
      ],
    );
  }
}

class _DailyRoutineTab extends ConsumerWidget {
  const _DailyRoutineTab({
    required this.dateKey,
    required this.selectedDate,
    required this.isFixedMode,
    required this.use24h,
    required this.onDateChanged,
    required this.onModeChanged,
  });

  final String dateKey;
  final DateTime selectedDate;
  final bool isFixedMode;
  final bool use24h;
  final ValueChanged<DateTime> onDateChanged;
  final ValueChanged<bool> onModeChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(appDatabaseProvider);

    return StreamBuilder<List<DailyScheduleBlock>>(
      stream: db.watchScheduleForDate(dateKey),
      builder: (context, snapshot) {
        final blocks = snapshot.data ?? [];
        return StreamBuilder<SleepSetting?>(
          stream: db.watchSleepSettings(),
          builder: (context, sleepSnap) {
            final sleep = sleepSnap.data;
            final overnightMins = sleep != null
                ? TimeUtils.computeOvernightSleepMinutes(
                    sleep.plannedBedtimeMinutes,
                    sleep.plannedWakeMinutes,
                  )
                : 300;
            final warnLowSleep = (sleep?.showLowSleepWarnings ?? true) &&
                overnightMins < AppConstants.warningSleepThresholdMinutes;

            return Scaffold(
              floatingActionButton: isFixedMode
                  ? null
                  : FloatingActionButton.extended(
                      onPressed: () => _showBlockEditor(context, db, dateKey),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Activity'),
                    ),
              body: ListView(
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
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(
                            value: true,
                            icon: Icon(Icons.lock_outline, size: 16),
                            label: Text('Fixed Mode'),
                          ),
                          ButtonSegment(
                            value: false,
                            icon: Icon(Icons.tune, size: 16),
                            label: Text('Flexible Mode'),
                          ),
                        ],
                        selected: {isFixedMode},
                        onSelectionChanged: (s) => onModeChanged(s.first),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Sleep Settings & Health Warning Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Icon(
                            Icons.bedtime_outlined,
                            color: warnLowSleep
                                ? AppColors.warningBorderLight
                                : AppColors.fitnessWellness,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Sleep Plan: ${(overnightMins / 60).toStringAsFixed(1)} hrs overnight + ${sleep?.plannedPowerNapMinutes ?? 25}m nap',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                if (warnLowSleep)
                                  const Text(
                                    'Warning: Under 6.5 hrs overnight sleep can degrade cognitive recall and trading discipline.',
                                    style: TextStyle(fontSize: 12),
                                  ),
                              ],
                            ),
                          ),
                          OutlinedButton(
                            onPressed: () =>
                                _showSleepSettingsDialog(context, db, sleep),
                            child: const Text('Sleep Settings'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!isFixedMode) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () async {
                            final moved = await db.rescheduleIncompleteBlocks(
                              fromDate: dateKey,
                              toDate: dateKey,
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Shifted $moved incomplete activities +1 hour forward.',
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.update, size: 18),
                          label: const Text('Shift Incomplete +1h'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final tomorrow = AppDatabase.dateKey(
                              selectedDate.add(const Duration(days: 1)),
                            );
                            final moved = await db.rescheduleIncompleteBlocks(
                              fromDate: dateKey,
                              toDate: tomorrow,
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Copied $moved incomplete activities to tomorrow ($tomorrow).',
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.next_plan_outlined, size: 18),
                          label: const Text('Move Incomplete to Tomorrow'),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  Card(
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: blocks.length,
                      separatorBuilder: (_, __) => const Divider(),
                      itemBuilder: (context, index) {
                        final b = blocks[index];
                        final done = b.status == 'completed';
                        final catColor = AppColors.categoryColor(b.category);
                        return ListTile(
                          leading: Checkbox(
                            value: done,
                            onChanged: (val) => db.toggleScheduleBlockCompletion(
                              b.id,
                              val ?? false,
                            ),
                          ),
                          title: Text(
                            b.title,
                            style: TextStyle(
                              decoration:
                                  done ? TextDecoration.lineThrough : null,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            '${TimeUtils.formatMinutes(b.startMinutes, use24Hour: use24h)} – ${TimeUtils.formatMinutes(b.endMinutes, use24Hour: use24h)} (${b.endMinutes - b.startMinutes} mins)',
                            style: AppTypography.tabularMetric
                                .copyWith(fontSize: 12),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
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
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: catColor,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Set Activity Reminder',
                                icon: const Icon(Icons.alarm_add_outlined, size: 20),
                                onPressed: () =>
                                    _scheduleReminderForBlock(context, ref, b),
                              ),
                              if (!isFixedMode) ...[
                                IconButton(
                                  tooltip: 'Edit Block',
                                  icon: const Icon(Icons.edit_outlined, size: 20),
                                  onPressed: () => _showBlockEditor(
                                    context,
                                    db,
                                    dateKey,
                                    existing: b,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Delete Block',
                                  icon: const Icon(Icons.delete_outline, size: 20),
                                  onPressed: () => db.deleteScheduleBlock(b.id),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 72),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _scheduleReminderForBlock(
    BuildContext context,
    WidgetRef ref,
    DailyScheduleBlock block,
  ) async {
    final db = ref.read(appDatabaseProvider);
    final notif = ref.read(notificationServiceProvider);
    final caps = await notif.checkAndRequestPermissions();

    final now = DateTime.now();
    final baseDay = DateTime(now.year, now.month, now.day);
    final trigger = baseDay.add(Duration(minutes: block.startMinutes));

    final created = await db.createReminder(
      blockId: block.id,
      title: block.title,
      scheduledAt: trigger,
      leadMinutes: block.reminderLeadMinutes,
      platformWarning: caps.warningMessage,
    );

    await notif.scheduleReminder(
      notificationId: created.id.hashCode & 0x7fffffff,
      title: 'MY LIFE OS: ${block.title}',
      body: 'Scheduled at ${TimeUtils.formatMinutes(block.startMinutes)}',
      triggerTime: trigger,
    );

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Reminder added for "${block.title}".'),
        ),
      );
    }
  }

  Future<void> _showBlockEditor(
    BuildContext context,
    AppDatabase db,
    String dateStr, {
    DailyScheduleBlock? existing,
  }) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    var category = existing?.category ?? 'study';
    var startMins = existing?.startMinutes ?? 480;
    var endMins = existing?.endMinutes ?? 540;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Schedule Activity' : 'Edit Activity'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Activity Title'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: AppConstants.scheduleCategories
                      .map((c) => DropdownMenuItem(
                            value: c,
                            child: Text(c.toUpperCase()),
                          ))
                      .toList(),
                  onChanged: (v) => setDialogState(() => category = v ?? 'study'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: ctx,
                            initialTime: TimeOfDay(
                              hour: startMins ~/ 60,
                              minute: startMins % 60,
                            ),
                          );
                          if (picked != null) {
                            setDialogState(() {
                              startMins = picked.hour * 60 + picked.minute;
                              if (endMins <= startMins) {
                                endMins = (startMins + 30).clamp(0, 1440);
                              }
                            });
                          }
                        },
                        child: Text('Start: ${TimeUtils.formatMinutes(startMins)}'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: ctx,
                            initialTime: TimeOfDay(
                              hour: (endMins ~/ 60) % 24,
                              minute: endMins % 60,
                            ),
                          );
                          if (picked != null) {
                            setDialogState(() {
                              final raw = picked.hour * 60 + picked.minute;
                              endMins = raw == 0 ? 1440 : raw;
                            });
                          }
                        },
                        child: Text('End: ${TimeUtils.formatMinutes(endMins)}'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Notes (Optional)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                await db.upsertScheduleBlock(
                  id: existing?.id,
                  scheduleDate: dateStr,
                  title: titleCtrl.text.trim(),
                  category: category,
                  startMinutes: startMins,
                  endMinutes: endMins > startMins ? endMins : startMins + 30,
                  notes: notesCtrl.text.trim(),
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

  Future<void> _showSleepSettingsDialog(
    BuildContext context,
    AppDatabase db,
    SleepSetting? current,
  ) async {
    var bedtime = current?.plannedBedtimeMinutes ?? 1380;
    var wake = current?.plannedWakeMinutes ?? 240;
    var nap = current?.plannedPowerNapMinutes ?? 25;
    var target = current?.targetOvernightMinutes ?? 420;
    var warnings = current?.showLowSleepWarnings ?? true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final overnight =
              TimeUtils.computeOvernightSleepMinutes(bedtime, wake);
          return AlertDialog(
            title: const Text('Editable Sleep Settings'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: const Text('Planned Bedtime'),
                  trailing: Text(TimeUtils.formatMinutes(bedtime)),
                  onTap: () async {
                    final p = await showTimePicker(
                      context: ctx,
                      initialTime: TimeOfDay(
                        hour: bedtime ~/ 60,
                        minute: bedtime % 60,
                      ),
                    );
                    if (p != null) {
                      setDialogState(() => bedtime = p.hour * 60 + p.minute);
                    }
                  },
                ),
                ListTile(
                  title: const Text('Planned Wake-up'),
                  trailing: Text(TimeUtils.formatMinutes(wake)),
                  onTap: () async {
                    final p = await showTimePicker(
                      context: ctx,
                      initialTime: TimeOfDay(
                        hour: wake ~/ 60,
                        minute: wake % 60,
                      ),
                    );
                    if (p != null) {
                      setDialogState(() => wake = p.hour * 60 + p.minute);
                    }
                  },
                ),
                Text(
                  'Calculated Overnight Sleep: ${(overnight / 60).toStringAsFixed(1)} hours',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show low-sleep health advisories'),
                  value: warnings,
                  onChanged: (v) => setDialogState(() => warnings = v),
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
                  await db.updateSleepSettings(
                    targetOvernightMinutes: target,
                    plannedBedtimeMinutes: bedtime,
                    plannedWakeMinutes: wake,
                    plannedPowerNapMinutes: nap,
                    showLowSleepWarnings: warnings,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save Sleep Plan'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TemplatesTab extends ConsumerWidget {
  const _TemplatesTab({required this.currentDateKey});

  final String currentDateKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(appDatabaseProvider);
    return StreamBuilder<List<ScheduleTemplate>>(
      stream: db.watchTemplates(),
      builder: (context, snapshot) {
        final templates = snapshot.data ?? [];
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Routine Templates (Switching preserves all past history)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: () async {
                    final ctrl = TextEditingController();
                    await showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Save Current Day as Template'),
                        content: TextField(
                          controller: ctrl,
                          decoration: const InputDecoration(
                            labelText: 'Template Name',
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () async {
                              if (ctrl.text.trim().isEmpty) return;
                              await db.saveCurrentDayAsCustomTemplate(
                                scheduleDate: currentDateKey,
                                templateName: ctrl.text.trim(),
                              );
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                            child: const Text('Save'),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                  label: const Text('Save Today as Template'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...templates.map(
              (tpl) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    leading: Icon(
                      tpl.isActive
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                    ),
                    title: Text(tpl.name),
                    subtitle: Text(tpl.description),
                    trailing: FilledButton(
                      onPressed: () async {
                        await db.applyTemplateToDate(
                          templateId: tpl.id,
                          targetDate: currentDateKey,
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Applied "${tpl.name}" to $currentDateKey (historical logs preserved).',
                              ),
                            ),
                          );
                        }
                      },
                      child: Text(tpl.isActive ? 'Re-Apply' : 'Activate'),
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
}

class _ReminderCenterTab extends ConsumerWidget {
  const _ReminderCenterTab({
    required this.osCaps,
    required this.onRecheckOs,
  });

  final PlatformNotificationCapabilities? osCaps;
  final VoidCallback onRecheckOs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(appDatabaseProvider);
    final notif = ref.watch(notificationServiceProvider);

    return StreamBuilder<List<ActivityReminder>>(
      stream: db.watchReminders(),
      builder: (context, snapshot) {
        final reminders = snapshot.data ?? [];
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (osCaps?.warningMessage != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warningBgDark,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.warningBorderDark),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: AppColors.warningTextDark),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        osCaps!.warningMessage!,
                        style: const TextStyle(color: AppColors.warningTextDark),
                      ),
                    ),
                    TextButton(
                      onPressed: onRecheckOs,
                      child: const Text('Recheck OS'),
                    ),
                  ],
                ),
              ),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () => _showCreateReminderDialog(context, db, notif),
                  icon: const Icon(Icons.add_alarm),
                  label: const Text('New Reminder'),
                ),
                OutlinedButton.icon(
                  onPressed: () => notif.showImmediateNotification(
                    id: 9999,
                    title: 'MY LIFE OS Test Alert',
                    body: 'Notifications are active on this device.',
                  ),
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: const Text('Test Notification Now'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (reminders.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'No custom reminders scheduled yet. Tap the alarm icon on any activity or click "New Reminder".',
                  ),
                ),
              )
            else
              ...reminders.map(
                (r) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: Switch(
                        value: r.isEnabled,
                        onChanged: (v) => db.toggleReminder(r.id, v),
                      ),
                      title: Text(r.title),
                      subtitle: Text(
                        '${DateFormat('dd MMM, HH:mm').format(r.scheduledAt)} • Lead ${r.leadMinutes}m • Repeat: ${r.repeatRule}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton(
                            onPressed: () => db.snoozeReminder(r.id, r.snoozeMinutes),
                            child: Text('Snooze ${r.snoozeMinutes}m'),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => db.deleteReminder(r.id),
                          ),
                        ],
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

  Future<void> _showCreateReminderDialog(
    BuildContext context,
    AppDatabase db,
    NotificationService notif,
  ) async {
    final titleCtrl = TextEditingController();
    var selectedTime = TimeOfDay.now();
    var leadMins = 5;
    var repeatRule = 'daily';
    var playSound = true;
    var vibrate = true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Create Activity Reminder'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Reminder Title'),
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Trigger Time'),
                  trailing: Text(selectedTime.format(ctx)),
                  onTap: () async {
                    final p = await showTimePicker(
                      context: ctx,
                      initialTime: selectedTime,
                    );
                    if (p != null) setDialogState(() => selectedTime = p);
                  },
                ),
                DropdownButtonFormField<int>(
                  value: leadMins,
                  decoration: const InputDecoration(labelText: 'Lead Reminder Before Activity'),
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('At start time (0m)')),
                    DropdownMenuItem(value: 5, child: Text('5 minutes before')),
                    DropdownMenuItem(value: 10, child: Text('10 minutes before')),
                    DropdownMenuItem(value: 15, child: Text('15 minutes before')),
                  ],
                  onChanged: (v) => setDialogState(() => leadMins = v ?? 5),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: repeatRule,
                  decoration: const InputDecoration(labelText: 'Repeat'),
                  items: const [
                    DropdownMenuItem(value: 'daily', child: Text('Daily')),
                    DropdownMenuItem(value: 'weekdays', child: Text('Weekdays')),
                    DropdownMenuItem(value: 'none', child: Text('One-time')),
                  ],
                  onChanged: (v) => setDialogState(() => repeatRule = v ?? 'daily'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sound'),
                  value: playSound,
                  onChanged: (v) => setDialogState(() => playSound = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Vibration'),
                  value: vibrate,
                  onChanged: (v) => setDialogState(() => vibrate = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                final now = DateTime.now();
                final scheduled = DateTime(
                  now.year,
                  now.month,
                  now.day,
                  selectedTime.hour,
                  selectedTime.minute,
                );
                final caps = await notif.checkAndRequestPermissions();
                final created = await db.createReminder(
                  title: titleCtrl.text.trim(),
                  scheduledAt: scheduled,
                  leadMinutes: leadMins,
                  playSound: playSound,
                  vibrate: vibrate,
                  repeatRule: repeatRule,
                  platformWarning: caps.warningMessage,
                );
                await notif.scheduleReminder(
                  notificationId: created.id.hashCode & 0x7fffffff,
                  title: created.title,
                  body: 'Scheduled reminder ($leadMins min lead)',
                  triggerTime: scheduled.subtract(Duration(minutes: leadMins)),
                  playSound: playSound,
                  vibrate: vibrate,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save Reminder'),
            ),
          ],
        ),
      ),
    );
  }
}
