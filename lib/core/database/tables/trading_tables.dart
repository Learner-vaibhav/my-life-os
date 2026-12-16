import 'package:drift/drift.dart';
import 'sync_metadata_mixin.dart';

class TradingChallenges extends Table with SyncMetadataMixin {
  TextColumn get title => text()();
  TextColumn get strategyName => text()();
  TextColumn get instrument => text()();
  TextColumn get timeframe => text()();
  DateTimeColumn get startDate => dateTime()();
  IntColumn get targetTradeCount => integer().withDefault(const Constant(100))();
  BoolColumn get allowMixedStrategies =>
      boolean().withDefault(const Constant(false))();
  TextColumn get status =>
      text().withDefault(const Constant('active'))();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

class Trades extends Table with SyncMetadataMixin {
  TextColumn get challengeId => text().nullable().references(
        TradingChallenges,
        #id,
        onDelete: KeyAction.setNull,
      )();
  IntColumn get tradeNumber => integer()();
  DateTimeColumn get tradeDate => dateTime()();
  TextColumn get instrument => text()();
  TextColumn get session => text()();
  TextColumn get strategy => text()();
  TextColumn get higherTimeframeBias => text()();
  TextColumn get higherTimeframePoi => text()();
  RealColumn get entryPrice => real()();
  RealColumn get stopLoss => real()();
  RealColumn get takeProfit => real()();
  RealColumn get plannedRr => real()();
  TextColumn get outcome => text()();
  RealColumn get realizedR => real().withDefault(const Constant(0.0))();
  TextColumn get entryNotes => text().withDefault(const Constant(''))();
  TextColumn get exitNotes => text().withDefault(const Constant(''))();
  TextColumn get mistakes => text().withDefault(const Constant(''))();
  TextColumn get lessons => text().withDefault(const Constant(''))();
  TextColumn get screenshotPathsJson =>
      text().withDefault(const Constant('[]'))();
}

class ChartAnalysisChecklists extends Table with SyncMetadataMixin {
  TextColumn get analysisDate => text()();
  TextColumn get instrument => text()();
  TextColumn get session => text()();
  TextColumn get higherTimeframeBias => text()();
  TextColumn get checklistItemsJson => text()();
  TextColumn get decision => text()();
  BoolColumn get countsAsValidAnalysis =>
      boolean().withDefault(const Constant(true))();
  TextColumn get linkedTradeId => text().nullable()();
  TextColumn get summaryNotes => text().withDefault(const Constant(''))();
}
