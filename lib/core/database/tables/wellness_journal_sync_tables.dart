import 'package:drift/drift.dart';
import 'sync_metadata_mixin.dart';

class FitnessLogs extends Table with SyncMetadataMixin {
  TextColumn get logDate => text()();
  IntColumn get walkingMinutes => integer().withDefault(const Constant(0))();
  RealColumn get walkingDistanceKm => real().withDefault(const Constant(0.0))();
  IntColumn get exerciseMinutes => integer().withDefault(const Constant(0))();
  TextColumn get workoutType => text().withDefault(const Constant(''))();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

class SleepLogs extends Table with SyncMetadataMixin {
  TextColumn get logDate => text()();
  IntColumn get overnightSleepMinutes => integer().withDefault(const Constant(0))();
  IntColumn get powerNapMinutes => integer().withDefault(const Constant(0))();
  IntColumn get sleepQualityRating => integer().withDefault(const Constant(3))();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

class LeisureLogs extends Table with SyncMetadataMixin {
  TextColumn get logDate => text()();
  TextColumn get activityName => text()();
  IntColumn get plannedMinutes => integer().withDefault(const Constant(60))();
  IntColumn get actualMinutes => integer().withDefault(const Constant(0))();
  IntColumn get dailyLimitMinutes => integer().withDefault(const Constant(90))();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

class DailyJournals extends Table with SyncMetadataMixin {
  TextColumn get journalDate => text()();
  TextColumn get completedTasksSummary => text().withDefault(const Constant(''))();
  TextColumn get incompleteTasksSummary => text().withDefault(const Constant(''))();
  TextColumn get majorAchievements => text().withDefault(const Constant(''))();
  TextColumn get tradingLessons => text().withDefault(const Constant(''))();
  TextColumn get studyProgressNotes => text().withDefault(const Constant(''))();
  TextColumn get mistakes => text().withDefault(const Constant(''))();
  TextColumn get distractions => text().withDefault(const Constant(''))();
  IntColumn get energyRating => integer().withDefault(const Constant(3))();
  IntColumn get moodRating => integer().withDefault(const Constant(3))();
  TextColumn get tomorrowPriorities => text().withDefault(const Constant(''))();
  TextColumn get dailyReviewReflection => text().withDefault(const Constant(''))();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
        {journalDate},
      ];
}

class SyncOutbox extends Table {
  IntColumn get seq => integer().autoIncrement()();
  TextColumn get targetTable => text()();
  TextColumn get recordId => text()();
  TextColumn get operation => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get queuedAt => dateTime().withDefault(currentDateAndTime)();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
}

class AppSettingsTable extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
