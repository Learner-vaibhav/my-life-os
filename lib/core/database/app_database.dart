import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:intl/intl.dart';

import '../constants/app_constants.dart';
import '../utils/id_generator.dart';
import '../utils/time_utils.dart';
import 'tables/habit_tables.dart';
import 'tables/schedule_tables.dart';
import 'tables/study_college_tables.dart';
import 'tables/trading_tables.dart';
import 'tables/wellness_journal_sync_tables.dart';

part 'app_database.g.dart';

class DashboardSnapshot {
  const DashboardSnapshot({
    required this.todayBlocks,
    required this.totalHabits,
    required this.completedHabitsToday,
    required this.bestActiveStreak,
    required this.totalTrades,
    required this.completedTrades,
    required this.winningTrades,
    required this.netR,
    required this.activeChallengeTitle,
    required this.activeChallengeTarget,
    required this.activeChallengeCompleted,
    required this.civilTotalTopics,
    required this.civilCompletedTopics,
    required this.govTotalTopics,
    required this.govCompletedTopics,
    required this.collegeTotalItems,
    required this.collegeCompletedItems,
    required this.hasTodayJournal,
    required this.plannedOvernightSleepMinutes,
    required this.showLowSleepWarnings,
    required this.isFixedMode,
  });

  final List<DailyScheduleBlock> todayBlocks;
  final int totalHabits;
  final int completedHabitsToday;
  final int bestActiveStreak;
  final int totalTrades;
  final int completedTrades;
  final int winningTrades;
  final double netR;
  final String? activeChallengeTitle;
  final int activeChallengeTarget;
  final int activeChallengeCompleted;
  final int civilTotalTopics;
  final int civilCompletedTopics;
  final int govTotalTopics;
  final int govCompletedTopics;
  final int collegeTotalItems;
  final int collegeCompletedItems;
  final bool hasTodayJournal;
  final int plannedOvernightSleepMinutes;
  final bool showLowSleepWarnings;
  final bool isFixedMode;

  int get completedBlocksCount =>
      todayBlocks.where((b) => b.status == 'completed').length;

  int get pendingBlocksCount =>
      todayBlocks.where((b) => b.status != 'completed').length;

  double get dailyCompletionRatio =>
      todayBlocks.isEmpty ? 0.0 : completedBlocksCount / todayBlocks.length;

  double get winRatePercent =>
      completedTrades == 0 ? 0.0 : (winningTrades / completedTrades) * 100.0;

  double get civilCompletionRatio =>
      civilTotalTopics == 0 ? 0.0 : civilCompletedTopics / civilTotalTopics;

  double get govCompletionRatio =>
      govTotalTopics == 0 ? 0.0 : govCompletedTopics / govTotalTopics;

  double get collegeCompletionRatio =>
      collegeTotalItems == 0 ? 0.0 : collegeCompletedItems / collegeTotalItems;
}

class HabitStats {
  const HabitStats({
    required this.habit,
    required this.currentStreak,
    required this.longestStreak,
    required this.completedCount30d,
    required this.missedCount30d,
    required this.completionRate30d,
  });

  final Habit habit;
  final int currentStreak;
  final int longestStreak;
  final int completedCount30d;
  final int missedCount30d;
  final double completionRate30d;
}

class TradingAnalyticsSummary {
  const TradingAnalyticsSummary({
    required this.totalTrades,
    required this.completedTrades,
    required this.wins,
    required this.losses,
    required this.breakevens,
    required this.winRate,
    required this.averageRr,
    required this.netR,
    required this.validAnalysisDays,
    required this.byStrategy,
    required this.byInstrument,
    required this.bySession,
    required this.byMonth,
    required this.cumulativeRSeries,
    required this.recordedMistakes,
  });

  final int totalTrades;
  final int completedTrades;
  final int wins;
  final int losses;
  final int breakevens;
  final double winRate;
  final double averageRr;
  final double netR;
  final int validAnalysisDays;
  final Map<String, ({int count, int wins, double netR})> byStrategy;
  final Map<String, ({int count, int wins, double netR})> byInstrument;
  final Map<String, ({int count, int wins, double netR})> bySession;
  final Map<String, double> byMonth;
  final List<double> cumulativeRSeries;
  final List<String> recordedMistakes;
}

class AnalyticsPeriodReport {
  const AnalyticsPeriodReport({
    required this.daysCount,
    required this.completedTasks,
    required this.totalTasks,
    required this.civilStudyMinutes,
    required this.govStudyMinutes,
    required this.tradingActionsCount,
    required this.exerciseMinutes,
    required this.walkingMinutes,
    required this.leisureActualMinutes,
    required this.habitCheckins,
    required this.dailyStudyTrend,
    required this.dailyTaskRateTrend,
  });

  final int daysCount;
  final int completedTasks;
  final int totalTasks;
  final int civilStudyMinutes;
  final int govStudyMinutes;
  final int tradingActionsCount;
  final int exerciseMinutes;
  final int walkingMinutes;
  final int leisureActualMinutes;
  final int habitCheckins;
  final List<({String label, double hours})> dailyStudyTrend;
  final List<({String label, double percent})> dailyTaskRateTrend;
}

@DriftDatabase(
  tables: [
    ScheduleTemplates,
    TemplateBlocks,
    DailyScheduleBlocks,
    ActivityReminders,
    SleepSettings,
    Habits,
    HabitLogs,
    TradingChallenges,
    Trades,
    ChartAnalysisChecklists,
    StudySubjects,
    StudyChapters,
    StudyTopics,
    StudySessions,
    GovExams,
    GovExamSubjects,
    GovExamTopics,
    GovMockTests,
    CollegeItems,
    FitnessLogs,
    SleepLogs,
    LeisureLogs,
    DailyJournals,
    SyncOutbox,
    AppSettingsTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => AppConstants.databaseSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await seedInitialData();
        },
      );

  static String dateKey(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);

  Future<void> _enqueueOutbox(
    String table,
    String recordId,
    String operation,
    Map<String, dynamic> payload,
  ) async {
    await into(syncOutbox).insert(
      SyncOutboxCompanion.insert(
        targetTable: table,
        recordId: recordId,
        operation: operation,
        payloadJson: jsonEncode(payload),
      ),
    );
  }

  Future<String> getSetting(String key, {String fallback = ''}) async {
    final row = await (select(appSettingsTable)
          ..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value ?? fallback;
  }

  Future<void> setSetting(String key, String value) async {
    await into(appSettingsTable).insertOnConflictUpdate(
      AppSettingsTableCompanion.insert(
        key: key,
        value: value,
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  // ===========================================================================
  // INITIAL SEEDING (Exact User Schedule + 6 Templates + 10 Default Habits)
  // ===========================================================================
  Future<void> seedInitialData() async {
    await transaction(() async {
      final existingTemplates = await select(scheduleTemplates).get();
      if (existingTemplates.isNotEmpty) return;

      final deviceId = IdGenerator.nextDeviceId();
      await setSetting('device_id', deviceId);
      await setSetting('schedule_mode', 'fixed');
      await setSetting('user_display_name', 'Personal Workspace');
      await setSetting('goal_walking_mins', '30');
      await setSetting('goal_exercise_mins', '30');
      await setSetting('goal_leisure_limit_mins', '90');

      await into(sleepSettings).insert(
        SleepSettingsCompanion.insert(
          id: IdGenerator.nextId(),
          targetOvernightMinutes: const Value(420),
          plannedBedtimeMinutes: const Value(1380),
          plannedWakeMinutes: const Value(240),
          plannedPowerNapMinutes: const Value(25),
          showLowSleepWarnings: const Value(true),
          deviceId: Value(deviceId),
        ),
      );

      final templates = [
        ScheduleTemplatesCompanion.insert(
          id: AppConstants.templateNormalId,
          name: 'Normal Day',
          templateType: 'normal',
          description: const Value('Original 04:00–23:00 daily discipline routine.'),
          isSystemDefault: const Value(true),
          isActive: const Value(true),
          deviceId: Value(deviceId),
        ),
        ScheduleTemplatesCompanion.insert(
          id: AppConstants.templateCollegeId,
          name: 'College Day',
          templateType: 'college',
          description: const Value('Routine tailored for college lectures, labs & project sprints.'),
          isSystemDefault: const Value(true),
          deviceId: Value(deviceId),
        ),
        ScheduleTemplatesCompanion.insert(
          id: AppConstants.templateHolidayId,
          name: 'Holiday',
          templateType: 'holiday',
          description: const Value('Weekend/Holiday deep backtesting, revision & recovery.'),
          isSystemDefault: const Value(true),
          deviceId: Value(deviceId),
        ),
        ScheduleTemplatesCompanion.insert(
          id: AppConstants.templateVillageId,
          name: 'Village/Travel Day',
          templateType: 'village',
          description: const Value('Lightweight offline routine during travel or village visits.'),
          isSystemDefault: const Value(true),
          deviceId: Value(deviceId),
        ),
        ScheduleTemplatesCompanion.insert(
          id: AppConstants.templateExamId,
          name: 'Examination Preparation Day',
          templateType: 'exam',
          description: const Value('Focused Civil Engineering & Gov Exam mock tests and revision.'),
          isSystemDefault: const Value(true),
          deviceId: Value(deviceId),
        ),
        ScheduleTemplatesCompanion.insert(
          id: AppConstants.templateCustomId,
          name: 'Custom Day',
          templateType: 'custom',
          description: const Value('Custom user-designed daily schedule.'),
          isSystemDefault: const Value(true),
          deviceId: Value(deviceId),
        ),
      ];

      for (final t in templates) {
        await into(scheduleTemplates).insert(t);
      }

      final originalBlocks = <({int start, int end, String title, String category})>[
        (start: 240, end: 255, title: 'Wake up and freshen up', category: 'routine'),
        (start: 255, end: 270, title: 'Chart analysis', category: 'trading'),
        (start: 270, end: 360, title: 'Previous-day revision', category: 'revision'),
        (start: 360, end: 370, title: 'Preparation', category: 'routine'),
        (start: 370, end: 430, title: 'Walking and exercise', category: 'fitness'),
        (start: 430, end: 480, title: 'Bath and power nap', category: 'rest'),
        (start: 480, end: 570, title: 'Civil Engineering study', category: 'study'),
        (start: 570, end: 630, title: 'Breakfast/lunch and college preparation', category: 'routine'),
        (start: 630, end: 1080, title: 'College, projects and skills', category: 'college'),
        (start: 1080, end: 1110, title: 'Fresh time and friends', category: 'leisure'),
        (start: 1110, end: 1200, title: 'Trading, mentor session or assignments', category: 'trading'),
        (start: 1200, end: 1260, title: 'Dinner and leisure', category: 'leisure'),
        (start: 1260, end: 1350, title: 'Civil Engineering study', category: 'study'),
        (start: 1350, end: 1380, title: 'Daily journal and planning', category: 'journal'),
        (start: 1380, end: 1440, title: 'Bedtime', category: 'sleep'),
      ];

      final todayStr = dateKey(DateTime.now());
      for (var i = 0; i < originalBlocks.length; i++) {
        final b = originalBlocks[i];
        final tplBlockId = IdGenerator.nextId();
        await into(templateBlocks).insert(
          TemplateBlocksCompanion.insert(
            id: tplBlockId,
            templateId: AppConstants.templateNormalId,
            title: b.title,
            category: b.category,
            startMinutes: b.start,
            endMinutes: b.end,
            sortOrder: Value(i),
            deviceId: Value(deviceId),
          ),
        );

        await into(dailyScheduleBlocks).insert(
          DailyScheduleBlocksCompanion.insert(
            id: IdGenerator.nextId(),
            scheduleDate: todayStr,
            templateId: const Value(AppConstants.templateNormalId),
            sourceBlockId: Value(tplBlockId),
            title: b.title,
            category: b.category,
            startMinutes: b.start,
            endMinutes: b.end,
            isFixedMode: const Value(true),
            deviceId: Value(deviceId),
          ),
        );
      }

      // Seed secondary template starter blocks so switching templates works out-of-the-box
      final secondarySeeds = <String, List<({int s, int e, String t, String c})>>{
        AppConstants.templateCollegeId: [
          (s: 240, e: 260, t: 'Wake up & morning check-in', c: 'routine'),
          (s: 260, e: 290, t: 'Pre-market chart analysis', c: 'trading'),
          (s: 290, e: 370, t: 'Previous-day revision', c: 'revision'),
          (s: 370, e: 420, t: 'Walking & exercise', c: 'fitness'),
          (s: 480, e: 570, t: 'Civil Engineering core study', c: 'study'),
          (s: 600, e: 1080, t: 'College lectures, labs & flyover project', c: 'college'),
          (s: 1110, e: 1200, t: 'NY Session trading & mentor review', c: 'trading'),
          (s: 1260, e: 1350, t: 'Assignment & exam prep', c: 'study'),
          (s: 1350, e: 1380, t: 'Daily journal & planning', c: 'journal'),
          (s: 1380, e: 1440, t: 'Bedtime', c: 'sleep'),
        ],
        AppConstants.templateHolidayId: [
          (s: 300, e: 330, t: 'Wake up & freshen up', c: 'routine'),
          (s: 330, e: 420, t: 'Walking, fitness & outdoor recovery', c: 'fitness'),
          (s: 480, e: 660, t: '100-Trade Challenge weekend backtesting', c: 'trading'),
          (s: 780, e: 960, t: 'Civil Engineering deep revision', c: 'study'),
          (s: 960, e: 1080, t: 'Gaming & leisure recovery window', c: 'leisure'),
          (s: 1110, e: 1230, t: 'Government Exam practice set', c: 'exam'),
          (s: 1320, e: 1380, t: 'Weekly review & journal', c: 'journal'),
          (s: 1380, e: 1440, t: 'Bedtime', c: 'sleep'),
        ],
        AppConstants.templateVillageId: [
          (s: 300, e: 330, t: 'Wake up & morning walk', c: 'fitness'),
          (s: 360, e: 420, t: 'Offline revision & flashcards', c: 'revision'),
          (s: 480, e: 540, t: 'HTF chart review & bias notes', c: 'trading'),
          (s: 1080, e: 1200, t: 'Family & leisure time', c: 'leisure'),
          (s: 1260, e: 1320, t: 'Daily journal & next-day plan', c: 'journal'),
          (s: 1320, e: 1440, t: 'Early bedtime recovery', c: 'sleep'),
        ],
        AppConstants.templateExamId: [
          (s: 240, e: 260, t: 'Wake up & freshen up', c: 'routine'),
          (s: 260, e: 420, t: 'Formula & short-notes revision', c: 'revision'),
          (s: 420, e: 460, t: 'Light walk & power nap', c: 'fitness'),
          (s: 480, e: 660, t: 'Full-length Mock Test / PYQ Drill', c: 'exam'),
          (s: 780, e: 960, t: 'Civil Engineering weak-topic repair', c: 'study'),
          (s: 1020, e: 1170, t: 'Mock test error analysis', c: 'exam'),
          (s: 1260, e: 1350, t: 'Light revision & recall', c: 'revision'),
          (s: 1350, e: 1380, t: 'Journal & sleep prep', c: 'journal'),
          (s: 1380, e: 1440, t: 'Bedtime', c: 'sleep'),
        ],
      };

      for (final entry in secondarySeeds.entries) {
        for (var i = 0; i < entry.value.length; i++) {
          final b = entry.value[i];
          await into(templateBlocks).insert(
            TemplateBlocksCompanion.insert(
              id: IdGenerator.nextId(),
              templateId: entry.key,
              title: b.t,
              category: b.c,
              startMinutes: b.s,
              endMinutes: b.e,
              sortOrder: Value(i),
              deviceId: Value(deviceId),
            ),
          );
        }
      }

      // 10 Default Habits (NEVER auto-completed)
      final defaultHabits = <({String name, String category, int? startMin})>[
        (name: 'Wake up at scheduled time', category: 'discipline', startMin: 240),
        (name: 'Daily chart analysis', category: 'trading', startMin: 255),
        (name: 'Daily revision', category: 'study', startMin: 270),
        (name: 'Civil Engineering study', category: 'study', startMin: 480),
        (name: 'Trading practice', category: 'trading', startMin: 1110),
        (name: 'Walking', category: 'fitness', startMin: 370),
        (name: 'Exercise', category: 'fitness', startMin: 370),
        (name: 'Journal', category: 'journal', startMin: 1350),
        (name: 'Sleep routine', category: 'wellness', startMin: 1380),
        (name: 'Government exam preparation', category: 'exam', startMin: null),
      ];

      for (var i = 0; i < defaultHabits.length; i++) {
        final h = defaultHabits[i];
        await into(habits).insert(
          HabitsCompanion.insert(
            id: IdGenerator.nextId(),
            name: h.name,
            category: h.category,
            linkedStartMinutes: Value(h.startMin),
            sortOrder: Value(i),
            isDefault: const Value(true),
            deviceId: Value(deviceId),
          ),
        );
      }
    });
  }

  // ===========================================================================
  // SCHEDULE, TEMPLATES, SLEEP SETTINGS & REMINDERS
  // ===========================================================================
  Future<void> ensureScheduleForDate(String dateStr) async {
    final existing = await (select(dailyScheduleBlocks)
          ..where((t) => t.scheduleDate.equals(dateStr) & t.deletedAt.isNull()))
        .get();
    if (existing.isNotEmpty) return;

    final activeTemplates = await (select(scheduleTemplates)
          ..where((t) => t.isActive.equals(true) & t.deletedAt.isNull()))
        .get();
    final template = activeTemplates.isNotEmpty
        ? activeTemplates.first
        : await (select(scheduleTemplates)
              ..where((t) => t.id.equals(AppConstants.templateNormalId)))
            .getSingle();

    final blocks = await (select(templateBlocks)
          ..where((t) =>
              t.templateId.equals(template.id) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.startMinutes)]))
        .get();

    final isFixed = (await getSetting('schedule_mode', fallback: 'fixed')) == 'fixed';

    await batch((b) {
      for (final tb in blocks) {
        b.insert(
          dailyScheduleBlocks,
          DailyScheduleBlocksCompanion.insert(
            id: IdGenerator.nextId(),
            scheduleDate: dateStr,
            templateId: Value(template.id),
            sourceBlockId: Value(tb.id),
            title: tb.title,
            category: tb.category,
            startMinutes: tb.startMinutes,
            endMinutes: tb.endMinutes,
            isFixedMode: Value(isFixed),
          ),
        );
      }
    });
  }

  Stream<List<DailyScheduleBlock>> watchScheduleForDate(String dateStr) {
    return (select(dailyScheduleBlocks)
          ..where((t) => t.scheduleDate.equals(dateStr) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.startMinutes)]))
        .watch();
  }

  Stream<List<ScheduleTemplate>> watchTemplates() {
    return (select(scheduleTemplates)
          ..where((t) => t.deletedAt.isNull()))
        .watch();
  }

  Stream<SleepSetting?> watchSleepSettings() {
    return (select(sleepSettings)..limit(1)).watchSingleOrNull();
  }

  Future<void> updateSleepSettings({
    required int targetOvernightMinutes,
    required int plannedBedtimeMinutes,
    required int plannedWakeMinutes,
    required int plannedPowerNapMinutes,
    required bool showLowSleepWarnings,
  }) async {
    final existing = await (select(sleepSettings)..limit(1)).getSingleOrNull();
    final now = DateTime.now();
    if (existing == null) {
      final id = IdGenerator.nextId();
      await into(sleepSettings).insert(
        SleepSettingsCompanion.insert(
          id: id,
          targetOvernightMinutes: Value(targetOvernightMinutes),
          plannedBedtimeMinutes: Value(plannedBedtimeMinutes),
          plannedWakeMinutes: Value(plannedWakeMinutes),
          plannedPowerNapMinutes: Value(plannedPowerNapMinutes),
          showLowSleepWarnings: Value(showLowSleepWarnings),
        ),
      );
      await _enqueueOutbox('sleep_settings', id, 'upsert', {'id': id});
    } else {
      await (update(sleepSettings)..where((t) => t.id.equals(existing.id))).write(
        SleepSettingsCompanion(
          targetOvernightMinutes: Value(targetOvernightMinutes),
          plannedBedtimeMinutes: Value(plannedBedtimeMinutes),
          plannedWakeMinutes: Value(plannedWakeMinutes),
          plannedPowerNapMinutes: Value(plannedPowerNapMinutes),
          showLowSleepWarnings: Value(showLowSleepWarnings),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
          version: Value(existing.version + 1),
        ),
      );
      await _enqueueOutbox('sleep_settings', existing.id, 'upsert', {'id': existing.id});
    }
  }

  Future<void> toggleScheduleBlockCompletion(String blockId, bool completed) async {
    final now = DateTime.now();
    final newStatus = completed ? 'completed' : 'pending';
    await (update(dailyScheduleBlocks)..where((t) => t.id.equals(blockId))).write(
      DailyScheduleBlocksCompanion(
        status: Value(newStatus),
        completedAt: Value(completed ? now : null),
        updatedAt: Value(now),
        syncStatus: const Value('pending'),
      ),
    );
    await _enqueueOutbox('daily_schedule_blocks', blockId, 'upsert', {
      'id': blockId,
      'status': newStatus,
    });
  }

  Future<void> upsertScheduleBlock({
    String? id,
    required String scheduleDate,
    required String title,
    required String category,
    required int startMinutes,
    required int endMinutes,
    bool reminderEnabled = true,
    int reminderLeadMinutes = 5,
    String notes = '',
  }) async {
    final now = DateTime.now();
    final blockId = id ?? IdGenerator.nextId();
    final isFixed = (await getSetting('schedule_mode', fallback: 'fixed')) == 'fixed';

    await into(dailyScheduleBlocks).insertOnConflictUpdate(
      DailyScheduleBlocksCompanion.insert(
        id: blockId,
        scheduleDate: scheduleDate,
        title: title,
        category: category,
        startMinutes: startMinutes,
        endMinutes: endMinutes,
        isFixedMode: Value(isFixed),
        reminderEnabled: Value(reminderEnabled),
        reminderLeadMinutes: Value(reminderLeadMinutes),
        notes: Value(notes),
        updatedAt: Value(now),
        syncStatus: const Value('pending'),
      ),
    );
    await _enqueueOutbox('daily_schedule_blocks', blockId, 'upsert', {
      'id': blockId,
      'title': title,
      'schedule_date': scheduleDate,
    });
  }

  Future<void> deleteScheduleBlock(String blockId) async {
    final now = DateTime.now();
    await (update(dailyScheduleBlocks)..where((t) => t.id.equals(blockId))).write(
      DailyScheduleBlocksCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncStatus: const Value('pending'),
      ),
    );
    await _enqueueOutbox('daily_schedule_blocks', blockId, 'delete', {'id': blockId});
  }

  Future<int> rescheduleIncompleteBlocks({
    required String fromDate,
    required String toDate,
  }) async {
    final incomplete = await (select(dailyScheduleBlocks)
          ..where((t) =>
              t.scheduleDate.equals(fromDate) &
              t.status.isNotValue('completed') &
              t.deletedAt.isNull()))
        .get();
    if (incomplete.isEmpty) return 0;

    final now = DateTime.now();
    for (final b in incomplete) {
      if (fromDate == toDate) {
        // Shift 60 mins forward within the same day (capped at 23:30)
        final dur = (b.endMinutes - b.startMinutes).clamp(15, 240);
        final newStart = (b.startMinutes + 60).clamp(0, 1440 - dur);
        await (update(dailyScheduleBlocks)..where((t) => t.id.equals(b.id))).write(
          DailyScheduleBlocksCompanion(
            startMinutes: Value(newStart),
            endMinutes: Value(newStart + dur),
            status: const Value('rescheduled'),
            updatedAt: Value(now),
            syncStatus: const Value('pending'),
          ),
        );
      } else {
        final newId = IdGenerator.nextId();
        await into(dailyScheduleBlocks).insert(
          DailyScheduleBlocksCompanion.insert(
            id: newId,
            scheduleDate: toDate,
            title: b.title,
            category: b.category,
            startMinutes: b.startMinutes,
            endMinutes: b.endMinutes,
            status: const Value('pending'),
            notes: Value(b.notes),
          ),
        );
      }
    }
    return incomplete.length;
  }

  /// Applies a selected template to [targetDate] while strictly preserving all
  /// historical days and completed tasks.
  Future<void> applyTemplateToDate({
    required String templateId,
    required String targetDate,
    bool preserveCompletedToday = true,
  }) async {
    await transaction(() async {
      // Mark selected template active
      await update(scheduleTemplates).write(
        const ScheduleTemplatesCompanion(isActive: Value(false)),
      );
      await (update(scheduleTemplates)..where((t) => t.id.equals(templateId))).write(
        const ScheduleTemplatesCompanion(isActive: Value(true)),
      );

      final existing = await (select(dailyScheduleBlocks)
            ..where((t) =>
                t.scheduleDate.equals(targetDate) & t.deletedAt.isNull()))
          .get();

      final now = DateTime.now();
      for (final b in existing) {
        if (preserveCompletedToday && b.status == 'completed') continue;
        await (update(dailyScheduleBlocks)..where((t) => t.id.equals(b.id))).write(
          DailyScheduleBlocksCompanion(
            deletedAt: Value(now),
            updatedAt: Value(now),
          ),
        );
      }

      final tplBlocks = await (select(templateBlocks)
            ..where((t) =>
                t.templateId.equals(templateId) & t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm.asc(t.startMinutes)]))
          .get();

      final isFixed = (await getSetting('schedule_mode', fallback: 'fixed')) == 'fixed';
      for (final tb in tplBlocks) {
        await into(dailyScheduleBlocks).insert(
          DailyScheduleBlocksCompanion.insert(
            id: IdGenerator.nextId(),
            scheduleDate: targetDate,
            templateId: Value(templateId),
            sourceBlockId: Value(tb.id),
            title: tb.title,
            category: tb.category,
            startMinutes: tb.startMinutes,
            endMinutes: tb.endMinutes,
            isFixedMode: Value(isFixed),
          ),
        );
      }
    });
  }

  Future<void> saveCurrentDayAsCustomTemplate({
    required String scheduleDate,
    required String templateName,
    String description = '',
  }) async {
    final blocks = await (select(dailyScheduleBlocks)
          ..where((t) =>
              t.scheduleDate.equals(scheduleDate) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.startMinutes)]))
        .get();
    final tplId = IdGenerator.nextId();
    await into(scheduleTemplates).insert(
      ScheduleTemplatesCompanion.insert(
        id: tplId,
        name: templateName,
        templateType: 'custom',
        description: Value(description),
        isSystemDefault: const Value(false),
      ),
    );
    for (var i = 0; i < blocks.length; i++) {
      final b = blocks[i];
      await into(templateBlocks).insert(
        TemplateBlocksCompanion.insert(
          id: IdGenerator.nextId(),
          templateId: tplId,
          title: b.title,
          category: b.category,
          startMinutes: b.startMinutes,
          endMinutes: b.endMinutes,
          sortOrder: Value(i),
        ),
      );
    }
  }

  // Reminders CRUD
  Stream<List<ActivityReminder>> watchReminders() {
    return (select(activityReminders)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.scheduledAt)]))
        .watch();
  }

  Future<ActivityReminder> createReminder({
    String? blockId,
    required String title,
    required DateTime scheduledAt,
    int leadMinutes = 5,
    bool playSound = true,
    bool vibrate = true,
    String soundKey = 'default',
    String repeatRule = 'daily',
    int snoozeMinutes = 5,
    String? platformWarning,
  }) async {
    final id = IdGenerator.nextId();
    final comp = ActivityRemindersCompanion.insert(
      id: id,
      blockId: Value(blockId),
      title: title,
      scheduledAt: scheduledAt,
      leadMinutes: Value(leadMinutes),
      playSound: Value(playSound),
      vibrate: Value(vibrate),
      soundKey: Value(soundKey),
      repeatRule: Value(repeatRule),
      snoozeMinutes: Value(snoozeMinutes),
      platformWarning: Value(platformWarning),
    );
    await into(activityReminders).insert(comp);
    await _enqueueOutbox('activity_reminders', id, 'upsert', {'id': id, 'title': title});
    return (select(activityReminders)..where((t) => t.id.equals(id))).getSingle();
  }

  Future<void> toggleReminder(String id, bool enabled) async {
    await (update(activityReminders)..where((t) => t.id.equals(id))).write(
      ActivityRemindersCompanion(
        isEnabled: Value(enabled),
        updatedAt: Value(DateTime.now()),
        syncStatus: const Value('pending'),
      ),
    );
  }

  Future<void> snoozeReminder(String id, int minutes) async {
    final existing =
        await (select(activityReminders)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (existing == null) return;
    await (update(activityReminders)..where((t) => t.id.equals(id))).write(
      ActivityRemindersCompanion(
        scheduledAt: Value(DateTime.now().add(Duration(minutes: minutes))),
        deliveryStatus: const Value('snoozed'),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> deleteReminder(String id) async {
    await (update(activityReminders)..where((t) => t.id.equals(id))).write(
      ActivityRemindersCompanion(
        deletedAt: Value(DateTime.now()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  // ===========================================================================
  // HABIT TRACKER (Strict Manual Completion + Historical Preservation)
  // ===========================================================================
  Stream<List<Habit>> watchActiveHabits() {
    return (select(habits)
          ..where((t) => t.isArchived.equals(false) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .watch();
  }

  Stream<List<HabitLog>> watchAllHabitLogs() {
    return (select(habitLogs)..where((t) => t.deletedAt.isNull())).watch();
  }

  Future<void> createCustomHabit({
    required String name,
    required String category,
    String description = '',
    int targetDaysPerWeek = 7,
  }) async {
    final id = IdGenerator.nextId();
    final existingCount = (await select(habits).get()).length;
    await into(habits).insert(
      HabitsCompanion.insert(
        id: id,
        name: name,
        category: category,
        description: Value(description),
        targetDaysPerWeek: Value(targetDaysPerWeek),
        sortOrder: Value(existingCount),
        isDefault: const Value(false),
      ),
    );
    await _enqueueOutbox('habits', id, 'upsert', {'id': id, 'name': name});
  }

  Future<void> archiveHabit(String habitId) async {
    await (update(habits)..where((t) => t.id.equals(habitId))).write(
      HabitsCompanion(
        isArchived: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Strictly manual completion toggle. Never called automatically.
  /// Preserves all other dates' history intact.
  Future<void> setHabitCompletion({
    required String habitId,
    required String logDate,
    required bool isCompleted,
    String note = '',
  }) async {
    final existing = await (select(habitLogs)
          ..where(
              (t) => t.habitId.equals(habitId) & t.logDate.equals(logDate)))
        .getSingleOrNull();
    final now = DateTime.now();
    if (existing == null) {
      final id = IdGenerator.nextId();
      await into(habitLogs).insert(
        HabitLogsCompanion.insert(
          id: id,
          habitId: habitId,
          logDate: logDate,
          isCompleted: Value(isCompleted),
          completedAt: Value(isCompleted ? now : null),
          note: Value(note),
        ),
      );
      await _enqueueOutbox('habit_logs', id, 'upsert', {'id': id});
    } else {
      await (update(habitLogs)..where((t) => t.id.equals(existing.id))).write(
        HabitLogsCompanion(
          isCompleted: Value(isCompleted),
          completedAt: Value(isCompleted ? now : null),
          note: Value(note.isEmpty ? existing.note : note),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );
      await _enqueueOutbox('habit_logs', existing.id, 'upsert', {'id': existing.id});
    }
  }

  List<HabitStats> computeHabitStatistics(
    List<Habit> habitsList,
    List<HabitLog> logsList,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final last30Keys = List.generate(
      30,
      (i) => dateKey(today.subtract(Duration(days: i))),
    ).toSet();

    return habitsList.map((h) {
      final completedDates = logsList
          .where((l) => l.habitId == h.id && l.isCompleted)
          .map((l) => l.logDate)
          .toSet();

      // Current streak
      var currentStreak = 0;
      DateTime? cursor = completedDates.contains(dateKey(today))
          ? today
          : (completedDates.contains(dateKey(yesterday)) ? yesterday : null);
      while (cursor != null && completedDates.contains(dateKey(cursor))) {
        currentStreak++;
        cursor = cursor.subtract(const Duration(days: 1));
      }

      // Longest streak across all recorded dates
      final sortedDates = completedDates.map(DateTime.parse).toList()..sort();
      var longestStreak = 0;
      var run = 0;
      DateTime? prev;
      for (final d in sortedDates) {
        if (prev != null && d.difference(prev).inDays == 1) {
          run++;
        } else {
          run = 1;
        }
        if (run > longestStreak) longestStreak = run;
        prev = d;
      }

      final completed30 =
          completedDates.where((d) => last30Keys.contains(d)).length;
      final missed30 = 30 - completed30;
      return HabitStats(
        habit: h,
        currentStreak: currentStreak,
        longestStreak: longestStreak,
        completedCount30d: completed30,
        missedCount30d: missed30,
        completionRate30d: (completed30 / 30.0) * 100.0,
      );
    }).toList();
  }

  // ===========================================================================
  // TRADING LAB (100-Trade Challenge, Trade Journal, SMC Checklist, Analytics)
  // ===========================================================================
  Stream<List<TradingChallenge>> watchTradingChallenges() {
    return (select(tradingChallenges)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Stream<List<Trade>> watchTrades() {
    return (select(trades)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.tradeDate)]))
        .watch();
  }

  Stream<List<ChartAnalysisChecklist>> watchChartChecklists() {
    return (select(chartAnalysisChecklists)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Future<String> createTradingChallenge({
    required String title,
    required String strategyName,
    required String instrument,
    required String timeframe,
    required DateTime startDate,
    int targetTradeCount = 100,
    bool allowMixedStrategies = false,
    String notes = '',
  }) async {
    final id = IdGenerator.nextId();
    await into(tradingChallenges).insert(
      TradingChallengesCompanion.insert(
        id: id,
        title: title,
        strategyName: strategyName,
        instrument: instrument,
        timeframe: timeframe,
        startDate: startDate,
        targetTradeCount: Value(targetTradeCount),
        allowMixedStrategies: Value(allowMixedStrategies),
        notes: Value(notes),
      ),
    );
    await _enqueueOutbox('trading_challenges', id, 'upsert', {'id': id});
    return id;
  }

  Future<void> recordTrade({
    String? id,
    String? challengeId,
    required DateTime tradeDate,
    required String instrument,
    required String session,
    required String strategy,
    required String higherTimeframeBias,
    required String higherTimeframePoi,
    required double entryPrice,
    required double stopLoss,
    required double takeProfit,
    required double plannedRr,
    required String outcome,
    required double realizedR,
    String entryNotes = '',
    String exitNotes = '',
    String mistakes = '',
    String lessons = '',
    List<String> screenshotPaths = const [],
  }) async {
    // Enforce strategy purity if linked to a single-strategy 100-Trade Challenge
    if (challengeId != null) {
      final challenge = await (select(tradingChallenges)
            ..where((t) => t.id.equals(challengeId)))
          .getSingleOrNull();
      if (challenge != null &&
          !challenge.allowMixedStrategies &&
          challenge.strategyName.trim().toLowerCase() !=
              strategy.trim().toLowerCase()) {
        throw StateError(
          'Strategy mismatch: Challenge "${challenge.title}" tracks "${challenge.strategyName}" only.',
        );
      }
    }

    final existingTrades = await (select(trades)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final tradeNumber = id != null
        ? (existingTrades.where((t) => t.id == id).firstOrNull?.tradeNumber ??
            existingTrades.length + 1)
        : (challengeId != null
            ? existingTrades.where((t) => t.challengeId == challengeId).length + 1
            : existingTrades.length + 1);

    final recordId = id ?? IdGenerator.nextId();
    await into(trades).insertOnConflictUpdate(
      TradesCompanion.insert(
        id: recordId,
        challengeId: Value(challengeId),
        tradeNumber: tradeNumber,
        tradeDate: tradeDate,
        instrument: instrument,
        session: session,
        strategy: strategy,
        higherTimeframeBias: higherTimeframeBias,
        higherTimeframePoi: higherTimeframePoi,
        entryPrice: entryPrice,
        stopLoss: stopLoss,
        takeProfit: takeProfit,
        plannedRr: plannedRr,
        outcome: outcome,
        realizedR: Value(realizedR),
        entryNotes: Value(entryNotes),
        exitNotes: Value(exitNotes),
        mistakes: Value(mistakes),
        lessons: Value(lessons),
        screenshotPathsJson: Value(jsonEncode(screenshotPaths)),
        updatedAt: Value(DateTime.now()),
        syncStatus: const Value('pending'),
      ),
    );
    await _enqueueOutbox('trades', recordId, 'upsert', {'id': recordId});
  }

  Future<void> deleteTrade(String id) async {
    await (update(trades)..where((t) => t.id.equals(id))).write(
      TradesCompanion(
        deletedAt: Value(DateTime.now()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> saveChartAnalysisChecklist({
    required String analysisDate,
    required String instrument,
    required String session,
    required String higherTimeframeBias,
    required List<Map<String, dynamic>> items,
    required String decision,
    String summaryNotes = '',
  }) async {
    final id = IdGenerator.nextId();
    await into(chartAnalysisChecklists).insert(
      ChartAnalysisChecklistsCompanion.insert(
        id: id,
        analysisDate: analysisDate,
        instrument: instrument,
        session: session,
        higherTimeframeBias: higherTimeframeBias,
        checklistItemsJson: jsonEncode(items),
        decision: decision,
        countsAsValidAnalysis: const Value(true),
        summaryNotes: Value(summaryNotes),
      ),
    );
    await _enqueueOutbox('chart_analysis_checklists', id, 'upsert', {'id': id});
  }

  TradingAnalyticsSummary computeTradingAnalytics(
    List<Trade> allTrades,
    List<ChartAnalysisChecklist> checklists,
  ) {
    final completed = allTrades.where((t) => t.outcome != 'open').toList();
    final wins = completed.where((t) => t.outcome == 'win').length;
    final losses = completed.where((t) => t.outcome == 'loss').length;
    final bes = completed.where((t) => t.outcome == 'breakeven').length;
    final winRate = completed.isEmpty ? 0.0 : (wins / completed.length) * 100.0;
    final avgRr = completed.isEmpty
        ? 0.0
        : completed.fold<double>(0.0, (s, t) => s + t.plannedRr) /
            completed.length;
    final netR = completed.fold<double>(0.0, (s, t) => s + t.realizedR);

    final byStrategy = <String, ({int count, int wins, double netR})>{};
    final byInstrument = <String, ({int count, int wins, double netR})>{};
    final bySession = <String, ({int count, int wins, double netR})>{};
    final byMonth = <String, double>{};
    final cumulativeR = <double>[];
    final mistakes = <String>[];

    final chronological = [...completed]
      ..sort((a, b) => a.tradeDate.compareTo(b.tradeDate));
    var runningR = 0.0;

    for (final t in chronological) {
      runningR += t.realizedR;
      cumulativeR.add(runningR);

      final isWin = t.outcome == 'win' ? 1 : 0;
      final sPrev = byStrategy[t.strategy] ?? (count: 0, wins: 0, netR: 0.0);
      byStrategy[t.strategy] = (
        count: sPrev.count + 1,
        wins: sPrev.wins + isWin,
        netR: sPrev.netR + t.realizedR,
      );

      final iPrev =
          byInstrument[t.instrument] ?? (count: 0, wins: 0, netR: 0.0);
      byInstrument[t.instrument] = (
        count: iPrev.count + 1,
        wins: iPrev.wins + isWin,
        netR: iPrev.netR + t.realizedR,
      );

      final sesPrev = bySession[t.session] ?? (count: 0, wins: 0, netR: 0.0);
      bySession[t.session] = (
        count: sesPrev.count + 1,
        wins: sesPrev.wins + isWin,
        netR: sesPrev.netR + t.realizedR,
      );

      final monthKey = DateFormat('yyyy-MM').format(t.tradeDate);
      byMonth[monthKey] = (byMonth[monthKey] ?? 0.0) + t.realizedR;

      if (t.mistakes.trim().isNotEmpty) {
        mistakes.add('#${t.tradeNumber} (${t.instrument}): ${t.mistakes.trim()}');
      }
    }

    final validAnalysisDates = checklists
        .where((c) => c.countsAsValidAnalysis)
        .map((c) => c.analysisDate)
        .toSet()
        .length;

    return TradingAnalyticsSummary(
      totalTrades: allTrades.length,
      completedTrades: completed.length,
      wins: wins,
      losses: losses,
      breakevens: bes,
      winRate: winRate,
      averageRr: avgRr,
      netR: netR,
      validAnalysisDays: validAnalysisDates,
      byStrategy: byStrategy,
      byInstrument: byInstrument,
      bySession: bySession,
      byMonth: byMonth,
      cumulativeRSeries: cumulativeR,
      recordedMistakes: mistakes,
    );
  }

  // ===========================================================================
  // STUDY MANAGER (A. Civil Engineering & B. Government Exam — Independent)
  // ===========================================================================
  Stream<List<StudySubject>> watchCivilSubjects() => (select(studySubjects)
        ..where((t) => t.deletedAt.isNull())
        ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
      .watch();

  Stream<List<StudyChapter>> watchCivilChapters() =>
      (select(studyChapters)..where((t) => t.deletedAt.isNull())).watch();

  Stream<List<StudyTopic>> watchCivilTopics() =>
      (select(studyTopics)..where((t) => t.deletedAt.isNull())).watch();

  Stream<List<StudySession>> watchStudySessions(String workspaceType) =>
      (select(studySessions)
            ..where((t) =>
                t.workspaceType.equals(workspaceType) & t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .watch();

  Future<void> addCivilSubject({
    required String code,
    required String name,
    String semester = '',
    int dailyTargetMinutes = 180,
  }) async {
    final id = IdGenerator.nextId();
    await into(studySubjects).insert(
      StudySubjectsCompanion.insert(
        id: id,
        code: Value(code),
        name: name,
        semester: Value(semester),
        dailyTargetMinutes: Value(dailyTargetMinutes),
      ),
    );
    await _enqueueOutbox('study_subjects', id, 'upsert', {'id': id});
  }

  Future<void> addCivilChapter({
    required String subjectId,
    required String title,
    int chapterNumber = 1,
  }) async {
    final id = IdGenerator.nextId();
    await into(studyChapters).insert(
      StudyChaptersCompanion.insert(
        id: id,
        subjectId: subjectId,
        title: title,
        chapterNumber: Value(chapterNumber),
      ),
    );
  }

  Future<void> addCivilTopic({
    required String subjectId,
    required String chapterId,
    required String title,
    String notes = '',
    List<String> attachmentPaths = const [],
  }) async {
    final id = IdGenerator.nextId();
    await into(studyTopics).insert(
      StudyTopicsCompanion.insert(
        id: id,
        subjectId: subjectId,
        chapterId: chapterId,
        title: title,
        notes: Value(notes),
        attachmentPathsJson: Value(jsonEncode(attachmentPaths)),
      ),
    );
  }

  Future<void> updateCivilTopicStatus(
    String topicId,
    String status, {
    bool incrementRevision = false,
    String? notes,
  }) async {
    final existing =
        await (select(studyTopics)..where((t) => t.id.equals(topicId))).getSingleOrNull();
    if (existing == null) return;
    final now = DateTime.now();
    await (update(studyTopics)..where((t) => t.id.equals(topicId))).write(
      StudyTopicsCompanion(
        status: Value(status),
        revisionCount: Value(
          incrementRevision ? existing.revisionCount + 1 : existing.revisionCount,
        ),
        lastRevisedAt: Value(incrementRevision ? now : existing.lastRevisedAt),
        notes: Value(notes ?? existing.notes),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> logStudySession({
    required String workspaceType,
    String? subjectId,
    String? topicId,
    required int durationMinutes,
    bool isRevision = false,
    String notes = '',
  }) async {
    final id = IdGenerator.nextId();
    await into(studySessions).insert(
      StudySessionsCompanion.insert(
        id: id,
        workspaceType: workspaceType,
        subjectId: Value(subjectId),
        topicId: Value(topicId),
        sessionDate: dateKey(DateTime.now()),
        durationMinutes: durationMinutes,
        isRevision: Value(isRevision),
        notes: Value(notes),
      ),
    );
    await _enqueueOutbox('study_sessions', id, 'upsert', {'id': id});
  }

  // Government Exam Workspace
  Stream<List<GovExam>> watchGovExams() =>
      (select(govExams)..where((t) => t.deletedAt.isNull())).watch();

  Stream<List<GovExamSubject>> watchGovExamSubjects() =>
      (select(govExamSubjects)..where((t) => t.deletedAt.isNull())).watch();

  Stream<List<GovExamTopic>> watchGovExamTopics() =>
      (select(govExamTopics)..where((t) => t.deletedAt.isNull())).watch();

  Stream<List<GovMockTest>> watchGovMockTests() => (select(govMockTests)
        ..where((t) => t.deletedAt.isNull())
        ..orderBy([(t) => OrderingTerm.desc(t.testDate)]))
      .watch();

  Future<String> createGovExam({
    required String examName,
    DateTime? targetExamDate,
    int dailyTargetMinutes = 120,
  }) async {
    final id = IdGenerator.nextId();
    await into(govExams).insert(
      GovExamsCompanion.insert(
        id: id,
        examName: examName,
        targetExamDate: Value(targetExamDate),
        dailyTargetMinutes: Value(dailyTargetMinutes),
      ),
    );
    return id;
  }

  Future<String> addGovExamSubject({
    required String examId,
    required String name,
  }) async {
    final id = IdGenerator.nextId();
    await into(govExamSubjects).insert(
      GovExamSubjectsCompanion.insert(
        id: id,
        examId: examId,
        name: name,
      ),
    );
    return id;
  }

  Future<void> addGovExamTopic({
    required String examId,
    required String examSubjectId,
    required String title,
    bool isWeakTopic = false,
  }) async {
    await into(govExamTopics).insert(
      GovExamTopicsCompanion.insert(
        id: IdGenerator.nextId(),
        examId: examId,
        examSubjectId: examSubjectId,
        title: title,
        isWeakTopic: Value(isWeakTopic),
      ),
    );
  }

  Future<void> updateGovTopic({
    required String topicId,
    String? status,
    bool? isWeakTopic,
    bool incrementRevision = false,
  }) async {
    final existing =
        await (select(govExamTopics)..where((t) => t.id.equals(topicId))).getSingleOrNull();
    if (existing == null) return;
    await (update(govExamTopics)..where((t) => t.id.equals(topicId))).write(
      GovExamTopicsCompanion(
        status: Value(status ?? existing.status),
        isWeakTopic: Value(isWeakTopic ?? existing.isWeakTopic),
        revisionCount: Value(
          incrementRevision ? existing.revisionCount + 1 : existing.revisionCount,
        ),
        nextRevisionDate: Value(
          incrementRevision
              ? DateTime.now().add(const Duration(days: 3))
              : existing.nextRevisionDate,
        ),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> recordGovMockTest({
    required String examId,
    required String testTitle,
    required DateTime testDate,
    required double scoreObtained,
    required double maxScore,
    String weakAreasNotes = '',
  }) async {
    final acc = maxScore <= 0 ? 0.0 : (scoreObtained / maxScore) * 100.0;
    await into(govMockTests).insert(
      GovMockTestsCompanion.insert(
        id: IdGenerator.nextId(),
        examId: examId,
        testTitle: testTitle,
        testDate: testDate,
        scoreObtained: scoreObtained,
        maxScore: maxScore,
        accuracyPercent: Value(acc),
        weakAreasNotes: Value(weakAreasNotes),
      ),
    );
  }

  // ===========================================================================
  // COLLEGE & PROJECT MANAGER
  // ===========================================================================
  Stream<List<CollegeItem>> watchCollegeItems() => (select(collegeItems)
        ..where((t) => t.deletedAt.isNull())
        ..orderBy([(t) => OrderingTerm.asc(t.deadline)]))
      .watch();

  Future<void> upsertCollegeItem({
    String? id,
    required String itemType,
    required String title,
    String courseOrProjectName = '',
    String description = '',
    DateTime? deadline,
    String submissionStatus = 'not_started',
    String priority = 'medium',
    int progressPercent = 0,
    bool usableInCollegeFreeSlot = true,
    String notes = '',
    List<String> attachmentPaths = const [],
  }) async {
    final recordId = id ?? IdGenerator.nextId();
    await into(collegeItems).insertOnConflictUpdate(
      CollegeItemsCompanion.insert(
        id: recordId,
        itemType: itemType,
        title: title,
        courseOrProjectName: Value(courseOrProjectName),
        description: Value(description),
        deadline: Value(deadline),
        submissionStatus: Value(submissionStatus),
        priority: Value(priority),
        progressPercent: Value(progressPercent),
        usableInCollegeFreeSlot: Value(usableInCollegeFreeSlot),
        notes: Value(notes),
        attachmentPathsJson: Value(jsonEncode(attachmentPaths)),
        updatedAt: Value(DateTime.now()),
        syncStatus: const Value('pending'),
      ),
    );
  }

  Future<void> deleteCollegeItem(String id) async {
    await (update(collegeItems)..where((t) => t.id.equals(id))).write(
      CollegeItemsCompanion(deletedAt: Value(DateTime.now())),
    );
  }

  // ===========================================================================
  // FITNESS, SLEEP & GAMING / LEISURE MANAGEMENT
  // ===========================================================================
  Stream<List<FitnessLog>> watchFitnessLogs() => (select(fitnessLogs)
        ..where((t) => t.deletedAt.isNull())
        ..orderBy([(t) => OrderingTerm.desc(t.logDate)]))
      .watch();

  Stream<List<SleepLog>> watchSleepLogs() => (select(sleepLogs)
        ..where((t) => t.deletedAt.isNull())
        ..orderBy([(t) => OrderingTerm.desc(t.logDate)]))
      .watch();

  Stream<List<LeisureLog>> watchLeisureLogs() => (select(leisureLogs)
        ..where((t) => t.deletedAt.isNull())
        ..orderBy([(t) => OrderingTerm.desc(t.logDate)]))
      .watch();

  Future<void> logFitness({
    required String logDate,
    required int walkingMinutes,
    required double walkingDistanceKm,
    required int exerciseMinutes,
    required String workoutType,
    required bool completed,
    String notes = '',
  }) async {
    await into(fitnessLogs).insert(
      FitnessLogsCompanion.insert(
        id: IdGenerator.nextId(),
        logDate: logDate,
        walkingMinutes: Value(walkingMinutes),
        walkingDistanceKm: Value(walkingDistanceKm),
        exerciseMinutes: Value(exerciseMinutes),
        workoutType: Value(workoutType),
        completed: Value(completed),
        notes: Value(notes),
      ),
    );
  }

  Future<void> logSleep({
    required String logDate,
    required int overnightSleepMinutes,
    required int powerNapMinutes,
    required int sleepQualityRating,
    String notes = '',
  }) async {
    await into(sleepLogs).insert(
      SleepLogsCompanion.insert(
        id: IdGenerator.nextId(),
        logDate: logDate,
        overnightSleepMinutes: Value(overnightSleepMinutes),
        powerNapMinutes: Value(powerNapMinutes),
        sleepQualityRating: Value(sleepQualityRating),
        notes: Value(notes),
      ),
    );
  }

  Future<void> logLeisure({
    required String logDate,
    required String activityName,
    required int plannedMinutes,
    required int actualMinutes,
    required int dailyLimitMinutes,
    String notes = '',
  }) async {
    await into(leisureLogs).insert(
      LeisureLogsCompanion.insert(
        id: IdGenerator.nextId(),
        logDate: logDate,
        activityName: activityName,
        plannedMinutes: Value(plannedMinutes),
        actualMinutes: Value(actualMinutes),
        dailyLimitMinutes: Value(dailyLimitMinutes),
        notes: Value(notes),
      ),
    );
  }

  // ===========================================================================
  // DAILY JOURNAL & SEARCHABLE ARCHIVE
  // ===========================================================================
  Stream<List<DailyJournal>> watchAllJournals() => (select(dailyJournals)
        ..where((t) => t.deletedAt.isNull())
        ..orderBy([(t) => OrderingTerm.desc(t.journalDate)]))
      .watch();

  Future<void> upsertDailyJournal({
    required String journalDate,
    required String completedTasksSummary,
    required String incompleteTasksSummary,
    required String majorAchievements,
    required String tradingLessons,
    required String studyProgressNotes,
    required String mistakes,
    required String distractions,
    required int energyRating,
    required int moodRating,
    required String tomorrowPriorities,
    required String dailyReviewReflection,
  }) async {
    final existing = await (select(dailyJournals)
          ..where((t) => t.journalDate.equals(journalDate)))
        .getSingleOrNull();
    final id = existing?.id ?? IdGenerator.nextId();
    await into(dailyJournals).insertOnConflictUpdate(
      DailyJournalsCompanion.insert(
        id: id,
        journalDate: journalDate,
        completedTasksSummary: Value(completedTasksSummary),
        incompleteTasksSummary: Value(incompleteTasksSummary),
        majorAchievements: Value(majorAchievements),
        tradingLessons: Value(tradingLessons),
        studyProgressNotes: Value(studyProgressNotes),
        mistakes: Value(mistakes),
        distractions: Value(distractions),
        energyRating: Value(energyRating),
        moodRating: Value(moodRating),
        tomorrowPriorities: Value(tomorrowPriorities),
        dailyReviewReflection: Value(dailyReviewReflection),
        updatedAt: Value(DateTime.now()),
        syncStatus: const Value('pending'),
      ),
    );
    await _enqueueOutbox('daily_journals', id, 'upsert', {'id': id});
  }

  // ===========================================================================
  // ANALYTICS (Strictly Computed From Real Recorded Data)
  // ===========================================================================
  Future<AnalyticsPeriodReport> buildAnalyticsReport(int daysCount) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateKeys = List.generate(
      daysCount,
      (i) => dateKey(today.subtract(Duration(days: daysCount - 1 - i))),
    );
    final dateSet = dateKeys.toSet();

    final blocks = await (select(dailyScheduleBlocks)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final sessions = await (select(studySessions)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final allTrades = await (select(trades)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final analyses = await (select(chartAnalysisChecklists)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final fitness = await (select(fitnessLogs)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final leisure = await (select(leisureLogs)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final hLogs = await (select(habitLogs)
          ..where((t) => t.isCompleted.equals(true) & t.deletedAt.isNull()))
        .get();

    final periodBlocks =
        blocks.where((b) => dateSet.contains(b.scheduleDate)).toList();
    final completedTasks =
        periodBlocks.where((b) => b.status == 'completed').length;

    final periodSessions =
        sessions.where((s) => dateSet.contains(s.sessionDate)).toList();
    final civilMins = periodSessions
        .where((s) => s.workspaceType == 'civil_engineering')
        .fold<int>(0, (sum, s) => sum + s.durationMinutes);
    final govMins = periodSessions
        .where((s) => s.workspaceType == 'gov_exam')
        .fold<int>(0, (sum, s) => sum + s.durationMinutes);

    final periodTrades = allTrades
        .where((t) => dateSet.contains(dateKey(t.tradeDate)))
        .length;
    final periodAnalyses =
        analyses.where((a) => dateSet.contains(a.analysisDate)).length;

    final periodFitness =
        fitness.where((f) => dateSet.contains(f.logDate)).toList();
    final exerciseMins =
        periodFitness.fold<int>(0, (s, f) => s + f.exerciseMinutes);
    final walkingMins =
        periodFitness.fold<int>(0, (s, f) => s + f.walkingMinutes);

    final leisureMins = leisure
        .where((l) => dateSet.contains(l.logDate))
        .fold<int>(0, (s, l) => s + l.actualMinutes);

    final habitCheckins =
        hLogs.where((l) => dateSet.contains(l.logDate)).length;

    final studyTrend = <({String label, double hours})>[];
    final taskTrend = <({String label, double percent})>[];
    for (final dk in dateKeys) {
      final shortLabel = dk.substring(5); // MM-DD
      final mins = periodSessions
          .where((s) => s.sessionDate == dk)
          .fold<int>(0, (sum, s) => sum + s.durationMinutes);
      studyTrend.add((label: shortLabel, hours: mins / 60.0));

      final dayBlocks =
          periodBlocks.where((b) => b.scheduleDate == dk).toList();
      final pct = dayBlocks.isEmpty
          ? 0.0
          : (dayBlocks.where((b) => b.status == 'completed').length /
                  dayBlocks.length) *
              100.0;
      taskTrend.add((label: shortLabel, percent: pct));
    }

    return AnalyticsPeriodReport(
      daysCount: daysCount,
      completedTasks: completedTasks,
      totalTasks: periodBlocks.length,
      civilStudyMinutes: civilMins,
      govStudyMinutes: govMins,
      tradingActionsCount: periodTrades + periodAnalyses,
      exerciseMinutes: exerciseMins,
      walkingMinutes: walkingMins,
      leisureActualMinutes: leisureMins,
      habitCheckins: habitCheckins,
      dailyStudyTrend: studyTrend,
      dailyTaskRateTrend: taskTrend,
    );
  }

  // ===========================================================================
  // JSON FULL BACKUP EXPORT & RESTORE / IMPORT (Conflict-Safe)
  // ===========================================================================
  Future<String> exportFullBackupJson() async {
    final data = <String, dynamic>{
      'app': AppConstants.appName,
      'schema_version': schemaVersion,
      'exported_at': DateTime.now().toIso8601String(),
      'habits': (await select(habits).get()).map((e) => e.toJson()).toList(),
      'habit_logs':
          (await select(habitLogs).get()).map((e) => e.toJson()).toList(),
      'trading_challenges': (await select(tradingChallenges).get())
          .map((e) => e.toJson())
          .toList(),
      'trades': (await select(trades).get()).map((e) => e.toJson()).toList(),
      'chart_analysis_checklists':
          (await select(chartAnalysisChecklists).get())
              .map((e) => e.toJson())
              .toList(),
      'study_subjects':
          (await select(studySubjects).get()).map((e) => e.toJson()).toList(),
      'study_chapters':
          (await select(studyChapters).get()).map((e) => e.toJson()).toList(),
      'study_topics':
          (await select(studyTopics).get()).map((e) => e.toJson()).toList(),
      'study_sessions':
          (await select(studySessions).get()).map((e) => e.toJson()).toList(),
      'gov_exams':
          (await select(govExams).get()).map((e) => e.toJson()).toList(),
      'gov_exam_subjects': (await select(govExamSubjects).get())
          .map((e) => e.toJson())
          .toList(),
      'gov_exam_topics':
          (await select(govExamTopics).get()).map((e) => e.toJson()).toList(),
      'gov_mock_tests':
          (await select(govMockTests).get()).map((e) => e.toJson()).toList(),
      'college_items':
          (await select(collegeItems).get()).map((e) => e.toJson()).toList(),
      'fitness_logs':
          (await select(fitnessLogs).get()).map((e) => e.toJson()).toList(),
      'sleep_logs':
          (await select(sleepLogs).get()).map((e) => e.toJson()).toList(),
      'leisure_logs':
          (await select(leisureLogs).get()).map((e) => e.toJson()).toList(),
      'daily_journals':
          (await select(dailyJournals).get()).map((e) => e.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  Future<int> importFullBackupJson(String jsonContent) async {
    final decoded = jsonDecode(jsonContent) as Map<String, dynamic>;
    var restoredRecords = 0;

    await transaction(() async {
      for (final raw in (decoded['habits'] as List<dynamic>? ?? [])) {
        final item = Habit.fromJson(raw as Map<String, dynamic>);
        await into(habits).insertOnConflictUpdate(item);
        restoredRecords++;
      }
      for (final raw in (decoded['habit_logs'] as List<dynamic>? ?? [])) {
        final item = HabitLog.fromJson(raw as Map<String, dynamic>);
        await into(habitLogs).insertOnConflictUpdate(item);
        restoredRecords++;
      }
      for (final raw in (decoded['trading_challenges'] as List<dynamic>? ?? [])) {
        final item = TradingChallenge.fromJson(raw as Map<String, dynamic>);
        await into(tradingChallenges).insertOnConflictUpdate(item);
        restoredRecords++;
      }
      for (final raw in (decoded['trades'] as List<dynamic>? ?? [])) {
        final item = Trade.fromJson(raw as Map<String, dynamic>);
        await into(trades).insertOnConflictUpdate(item);
        restoredRecords++;
      }
      for (final raw
          in (decoded['chart_analysis_checklists'] as List<dynamic>? ?? [])) {
        final item =
            ChartAnalysisChecklist.fromJson(raw as Map<String, dynamic>);
        await into(chartAnalysisChecklists).insertOnConflictUpdate(item);
        restoredRecords++;
      }
      for (final raw in (decoded['study_subjects'] as List<dynamic>? ?? [])) {
        final item = StudySubject.fromJson(raw as Map<String, dynamic>);
        await into(studySubjects).insertOnConflictUpdate(item);
        restoredRecords++;
      }
      for (final raw in (decoded['study_chapters'] as List<dynamic>? ?? [])) {
        final item = StudyChapter.fromJson(raw as Map<String, dynamic>);
        await into(studyChapters).insertOnConflictUpdate(item);
        restoredRecords++;
      }
      for (final raw in (decoded['study_topics'] as List<dynamic>? ?? [])) {
        final item = StudyTopic.fromJson(raw as Map<String, dynamic>);
        await into(studyTopics).insertOnConflictUpdate(item);
        restoredRecords++;
      }
      for (final raw in (decoded['study_sessions'] as List<dynamic>? ?? [])) {
        final item = StudySession.fromJson(raw as Map<String, dynamic>);
        await into(studySessions).insertOnConflictUpdate(item);
        restoredRecords++;
      }
      for (final raw in (decoded['gov_exams'] as List<dynamic>? ?? [])) {
        final item = GovExam.fromJson(raw as Map<String, dynamic>);
        await into(govExams).insertOnConflictUpdate(item);
        restoredRecords++;
      }
      for (final raw in (decoded['gov_exam_subjects'] as List<dynamic>? ?? [])) {
        final item = GovExamSubject.fromJson(raw as Map<String, dynamic>);
        await into(govExamSubjects).insertOnConflictUpdate(item);
        restoredRecords++;
      }
      for (final raw in (decoded['gov_exam_topics'] as List<dynamic>? ?? [])) {
        final item = GovExamTopic.fromJson(raw as Map<String, dynamic>);
        await into(govExamTopics).insertOnConflictUpdate(item);
        restoredRecords++;
      }
      for (final raw in (decoded['gov_mock_tests'] as List<dynamic>? ?? [])) {
        final item = GovMockTest.fromJson(raw as Map<String, dynamic>);
        await into(govMockTests).insertOnConflictUpdate(item);
        restoredRecords++;
      }
      for (final raw in (decoded['college_items'] as List<dynamic>? ?? [])) {
        final item = CollegeItem.fromJson(raw as Map<String, dynamic>);
        await into(collegeItems).insertOnConflictUpdate(item);
        restoredRecords++;
      }
      for (final raw in (decoded['fitness_logs'] as List<dynamic>? ?? [])) {
        final item = FitnessLog.fromJson(raw as Map<String, dynamic>);
        await into(fitnessLogs).insertOnConflictUpdate(item);
        restoredRecords++;
      }
      for (final raw in (decoded['sleep_logs'] as List<dynamic>? ?? [])) {
        final item = SleepLog.fromJson(raw as Map<String, dynamic>);
        await into(sleepLogs).insertOnConflictUpdate(item);
        restoredRecords++;
      }
      for (final raw in (decoded['leisure_logs'] as List<dynamic>? ?? [])) {
        final item = LeisureLog.fromJson(raw as Map<String, dynamic>);
        await into(leisureLogs).insertOnConflictUpdate(item);
        restoredRecords++;
      }
      for (final raw in (decoded['daily_journals'] as List<dynamic>? ?? [])) {
        final item = DailyJournal.fromJson(raw as Map<String, dynamic>);
        await into(dailyJournals).insertOnConflictUpdate(item);
        restoredRecords++;
      }
    });

    return restoredRecords;
  }

  // ===========================================================================
  // DASHBOARD LIVE SNAPSHOT STREAM
  // ===========================================================================
  Stream<DashboardSnapshot> watchDashboardSnapshot(String todayStr) {
    return customSelect(
      'SELECT 1',
      readsFrom: {
        dailyScheduleBlocks,
        habits,
        habitLogs,
        tradingChallenges,
        trades,
        studyTopics,
        govExamTopics,
        collegeItems,
        dailyJournals,
        sleepSettings,
        appSettingsTable,
      },
    ).watch().asyncMap((_) => _buildDashboardSnapshot(todayStr));
  }

  Future<DashboardSnapshot> _buildDashboardSnapshot(String todayStr) async {
    await ensureScheduleForDate(todayStr);

    final blocks = await (select(dailyScheduleBlocks)
          ..where((t) =>
              t.scheduleDate.equals(todayStr) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.startMinutes)]))
        .get();

    final activeHabits = await (select(habits)
          ..where((t) => t.isArchived.equals(false) & t.deletedAt.isNull()))
        .get();

    final todayLogs = await (select(habitLogs)
          ..where((t) =>
              t.logDate.equals(todayStr) &
              t.isCompleted.equals(true) &
              t.deletedAt.isNull()))
        .get();

    final allCompletedLogs = await (select(habitLogs)
          ..where((t) => t.isCompleted.equals(true) & t.deletedAt.isNull()))
        .get();

    final habitStatsList = computeHabitStatistics(activeHabits, allCompletedLogs);
    final bestStreak = habitStatsList.isEmpty
        ? 0
        : habitStatsList
            .map((s) => s.currentStreak)
            .reduce((a, b) => a > b ? a : b);

    final allTrades = await (select(trades)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final completedTrades =
        allTrades.where((t) => t.outcome != 'open').toList();
    final winningTrades =
        completedTrades.where((t) => t.outcome == 'win').length;
    final netR = completedTrades.fold<double>(0.0, (sum, t) => sum + t.realizedR);

    final activeChallenge = await (select(tradingChallenges)
          ..where((t) => t.status.equals('active') & t.deletedAt.isNull())
          ..limit(1))
        .getSingleOrNull();

    final challengeCompletedCount = activeChallenge == null
        ? 0
        : completedTrades
            .where((t) => t.challengeId == activeChallenge.id)
            .length;

    final civilTopics = await (select(studyTopics)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final civilCompleted =
        civilTopics.where((t) => t.status == 'completed').length;

    final govTopics = await (select(govExamTopics)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final govCompleted =
        govTopics.where((t) => t.status == 'completed').length;

    final collegeAll = await (select(collegeItems)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final collegeDone = collegeAll
        .where((c) =>
            c.submissionStatus == 'completed' ||
            c.submissionStatus == 'submitted')
        .length;

    final todayJournal = await (select(dailyJournals)
          ..where(
              (t) => t.journalDate.equals(todayStr) & t.deletedAt.isNull()))
        .getSingleOrNull();

    final sleepCfg = await (select(sleepSettings)..limit(1)).getSingleOrNull();
    final overnightMins = sleepCfg != null
        ? TimeUtils.computeOvernightSleepMinutes(
            sleepCfg.plannedBedtimeMinutes,
            sleepCfg.plannedWakeMinutes,
          )
        : 300;

    final modeStr = await getSetting('schedule_mode', fallback: 'fixed');

    return DashboardSnapshot(
      todayBlocks: blocks,
      totalHabits: activeHabits.length,
      completedHabitsToday: todayLogs.length,
      bestActiveStreak: bestStreak,
      totalTrades: allTrades.length,
      completedTrades: completedTrades.length,
      winningTrades: winningTrades,
      netR: netR,
      activeChallengeTitle: activeChallenge?.title,
      activeChallengeTarget: activeChallenge?.targetTradeCount ?? 100,
      activeChallengeCompleted: challengeCompletedCount,
      civilTotalTopics: civilTopics.length,
      civilCompletedTopics: civilCompleted,
      govTotalTopics: govTopics.length,
      govCompletedTopics: govCompleted,
      collegeTotalItems: collegeAll.length,
      collegeCompletedItems: collegeDone,
      hasTodayJournal: todayJournal != null,
      plannedOvernightSleepMinutes: overnightMins,
      showLowSleepWarnings: sleepCfg?.showLowSleepWarnings ?? true,
      isFixedMode: modeStr == 'fixed',
    );
  }
}
