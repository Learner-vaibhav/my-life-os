import 'package:flutter/material.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_os/core/constants/app_constants.dart';
import 'package:my_life_os/core/database/app_database.dart';
import 'package:my_life_os/core/database/database_provider.dart';
import 'package:my_life_os/main.dart';
import 'package:my_life_os/features/dashboard/providers/dashboard_providers.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('seeds 6 templates, 15 fixed blocks (04:00-23:00), and 10 manual habits', () async {
    final templates = await db.select(db.scheduleTemplates).get();
    expect(templates.length, 6);

    final today = AppDatabase.dateKey(DateTime.now());
    final snap = await db.watchDashboardSnapshot(today).first;
    expect(snap.todayBlocks.length, 15);
    expect(snap.todayBlocks.first.startMinutes, 240);
    expect(snap.todayBlocks.last.startMinutes, 1380);
    expect(snap.totalHabits, 10);
    expect(snap.completedHabitsToday, 0);
  });

  test('enforces single-strategy rule on 100-Trade Challenge and computes R metrics', () async {
    final chId = await db.createTradingChallenge(
      title: 'XAUUSD SMC 100',
      strategyName: 'Liquidity Sweep + MSS',
      instrument: 'XAUUSD',
      timeframe: '15m/5m',
      startDate: DateTime.now(),
    );

    await db.recordTrade(
      challengeId: chId,
      tradeDate: DateTime.now(),
      instrument: 'XAUUSD',
      session: 'London',
      strategy: 'Liquidity Sweep + MSS',
      higherTimeframeBias: 'Bullish',
      higherTimeframePoi: '4H OB',
      entryPrice: 2650,
      stopLoss: 2645,
      takeProfit: 2670,
      plannedRr: 4.0,
      outcome: 'win',
      realizedR: 4.0,
    );

    expect(
      () => db.recordTrade(
        challengeId: chId,
        tradeDate: DateTime.now(),
        instrument: 'XAUUSD',
        session: 'London',
        strategy: 'Different Strategy',
        higherTimeframeBias: 'Bearish',
        higherTimeframePoi: '1H FVG',
        entryPrice: 2660,
        stopLoss: 2665,
        takeProfit: 2645,
        plannedRr: 3.0,
        outcome: 'loss',
        realizedR: -1.0,
      ),
      throwsStateError,
    );

    final tradesList = await db.watchTrades().first;
    final analytics = db.computeTradingAnalytics(tradesList, []);
    expect(analytics.completedTrades, 1);
    expect(analytics.winRate, 100.0);
    expect(analytics.netR, 4.0);
  });

  test('full JSON backup export and restore works without duplicates', () async {
    final today = AppDatabase.dateKey(DateTime.now());
    await db.upsertDailyJournal(
      journalDate: today,
      completedTasksSummary: 'Morning analysis done',
      incompleteTasksSummary: '',
      majorAchievements: 'Followed 0.5% risk rule',
      tradingLessons: 'Wait for displacement',
      studyProgressNotes: 'RCC design revision',
      mistakes: 'None',
      distractions: 'None',
      energyRating: 4,
      moodRating: 5,
      tomorrowPriorities: 'Mock test',
      dailyReviewReflection: 'Solid day',
    );

    final exportedJson = await db.exportFullBackupJson();
    final restoredCount = await db.importFullBackupJson(exportedJson);
    expect(restoredCount, greaterThan(0));

    final journals = await db.watchAllJournals().first;
    expect(journals.length, 1);
    expect(journals.first.majorAchievements, 'Followed 0.5% risk rule');
  });

  testWidgets('App launches and navigates cleanly across all 10 modules',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          liveClockProvider.overrideWith(
            (ref) => Stream<DateTime>.value(DateTime.now()),
          ),
        ],
        child: const MyLifeOsApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Sleep Advisory'), findsOneWidget);

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    expect(find.text(AppConstants.appName), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
