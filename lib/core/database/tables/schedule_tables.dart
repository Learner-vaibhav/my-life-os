import 'package:drift/drift.dart';
import 'sync_metadata_mixin.dart';

class ScheduleTemplates extends Table with SyncMetadataMixin {
  TextColumn get name => text()();
  TextColumn get templateType => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  BoolColumn get isSystemDefault =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get isActive => boolean().withDefault(const Constant(false))();
}

class TemplateBlocks extends Table with SyncMetadataMixin {
  TextColumn get templateId =>
      text().references(ScheduleTemplates, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  TextColumn get category => text()();
  IntColumn get startMinutes => integer()();
  IntColumn get endMinutes => integer()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get reminderEnabled =>
      boolean().withDefault(const Constant(true))();
  IntColumn get reminderLeadMinutes =>
      integer().withDefault(const Constant(5))();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

class DailyScheduleBlocks extends Table with SyncMetadataMixin {
  TextColumn get scheduleDate => text()();
  TextColumn get templateId => text().nullable()();
  TextColumn get sourceBlockId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get category => text()();
  IntColumn get startMinutes => integer()();
  IntColumn get endMinutes => integer()();
  TextColumn get status =>
      text().withDefault(const Constant('pending'))();
  DateTimeColumn get completedAt => dateTime().nullable()();
  BoolColumn get isFixedMode => boolean().withDefault(const Constant(true))();
  BoolColumn get reminderEnabled =>
      boolean().withDefault(const Constant(true))();
  IntColumn get reminderLeadMinutes =>
      integer().withDefault(const Constant(5))();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

class ActivityReminders extends Table with SyncMetadataMixin {
  TextColumn get blockId => text().nullable()();
  TextColumn get title => text()();
  DateTimeColumn get scheduledAt => dateTime()();
  IntColumn get leadMinutes => integer().withDefault(const Constant(0))();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();
  BoolColumn get playSound => boolean().withDefault(const Constant(true))();
  BoolColumn get vibrate => boolean().withDefault(const Constant(true))();
  TextColumn get soundKey => text().withDefault(const Constant('default'))();
  TextColumn get repeatRule =>
      text().withDefault(const Constant('daily'))();
  IntColumn get snoozeMinutes => integer().withDefault(const Constant(5))();
  TextColumn get deliveryStatus =>
      text().withDefault(const Constant('scheduled'))();
  TextColumn get platformWarning => text().nullable()();
}

class SleepSettings extends Table with SyncMetadataMixin {
  IntColumn get targetOvernightMinutes =>
      integer().withDefault(const Constant(420))();
  IntColumn get plannedBedtimeMinutes =>
      integer().withDefault(const Constant(1380))();
  IntColumn get plannedWakeMinutes =>
      integer().withDefault(const Constant(240))();
  IntColumn get plannedPowerNapMinutes =>
      integer().withDefault(const Constant(25))();
  BoolColumn get showLowSleepWarnings =>
      boolean().withDefault(const Constant(true))();
}
