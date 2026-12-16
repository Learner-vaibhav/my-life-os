import 'package:drift/drift.dart';
import 'sync_metadata_mixin.dart';

class StudySubjects extends Table with SyncMetadataMixin {
  TextColumn get code => text().withDefault(const Constant(''))();
  TextColumn get name => text()();
  TextColumn get semester => text().withDefault(const Constant(''))();
  IntColumn get dailyTargetMinutes => integer().withDefault(const Constant(180))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

class StudyChapters extends Table with SyncMetadataMixin {
  TextColumn get subjectId =>
      text().references(StudySubjects, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  IntColumn get chapterNumber => integer().withDefault(const Constant(1))();
}

class StudyTopics extends Table with SyncMetadataMixin {
  TextColumn get chapterId =>
      text().references(StudyChapters, #id, onDelete: KeyAction.cascade)();
  TextColumn get subjectId => text()();
  TextColumn get title => text()();
  TextColumn get status =>
      text().withDefault(const Constant('pending'))();
  IntColumn get revisionCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastRevisedAt => dateTime().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  TextColumn get attachmentPathsJson =>
      text().withDefault(const Constant('[]'))();
}

class StudySessions extends Table with SyncMetadataMixin {
  TextColumn get workspaceType => text()();
  TextColumn get subjectId => text().nullable()();
  TextColumn get topicId => text().nullable()();
  TextColumn get sessionDate => text()();
  IntColumn get durationMinutes => integer()();
  BoolColumn get isRevision => boolean().withDefault(const Constant(false))();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

class GovExams extends Table with SyncMetadataMixin {
  TextColumn get examName => text()();
  DateTimeColumn get targetExamDate => dateTime().nullable()();
  IntColumn get dailyTargetMinutes => integer().withDefault(const Constant(120))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

class GovExamSubjects extends Table with SyncMetadataMixin {
  TextColumn get examId =>
      text().references(GovExams, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

class GovExamTopics extends Table with SyncMetadataMixin {
  TextColumn get examSubjectId =>
      text().references(GovExamSubjects, #id, onDelete: KeyAction.cascade)();
  TextColumn get examId => text()();
  TextColumn get title => text()();
  TextColumn get status =>
      text().withDefault(const Constant('pending'))();
  BoolColumn get isWeakTopic => boolean().withDefault(const Constant(false))();
  IntColumn get revisionCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextRevisionDate => dateTime().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

class GovMockTests extends Table with SyncMetadataMixin {
  TextColumn get examId =>
      text().references(GovExams, #id, onDelete: KeyAction.cascade)();
  TextColumn get testTitle => text()();
  DateTimeColumn get testDate => dateTime()();
  RealColumn get scoreObtained => real()();
  RealColumn get maxScore => real()();
  RealColumn get accuracyPercent => real().withDefault(const Constant(0.0))();
  TextColumn get weakAreasNotes => text().withDefault(const Constant(''))();
}

class CollegeItems extends Table with SyncMetadataMixin {
  TextColumn get itemType => text()();
  TextColumn get title => text()();
  TextColumn get courseOrProjectName => text().withDefault(const Constant(''))();
  TextColumn get description => text().withDefault(const Constant(''))();
  DateTimeColumn get deadline => dateTime().nullable()();
  TextColumn get submissionStatus =>
      text().withDefault(const Constant('not_started'))();
  TextColumn get priority =>
      text().withDefault(const Constant('medium'))();
  IntColumn get progressPercent => integer().withDefault(const Constant(0))();
  BoolColumn get usableInCollegeFreeSlot =>
      boolean().withDefault(const Constant(true))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  TextColumn get attachmentPathsJson =>
      text().withDefault(const Constant('[]'))();
}
