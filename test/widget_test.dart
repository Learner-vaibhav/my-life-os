import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";
import "package:my_life_os/core/database/app_database.dart";
import "package:my_life_os/features/dashboard/providers/dashboard_providers.dart";
import "package:my_life_os/main.dart";

void main() {
  testWidgets("MY LIFE OS launches successfully", (tester) async {
    const snapshot = DashboardSnapshot(
      todayBlocks: [],
      totalHabits: 0,
      completedHabitsToday: 0,
      bestActiveStreak: 0,
      totalTrades: 0,
      completedTrades: 0,
      winningTrades: 0,
      netR: 0,
      activeChallengeTitle: null,
      activeChallengeTarget: 0,
      activeChallengeCompleted: 0,
      civilTotalTopics: 0,
      civilCompletedTopics: 0,
      govTotalTopics: 0,
      govCompletedTopics: 0,
      collegeTotalItems: 0,
      collegeCompletedItems: 0,
      hasTodayJournal: false,
      plannedOvernightSleepMinutes: 0,
      showLowSleepWarnings: false,
      isFixedMode: false,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          liveClockProvider.overrideWith(
            (ref) => Stream<DateTime>.value(DateTime.now()),
          ),
          dashboardSnapshotProvider.overrideWith(
            (ref) => Stream<DashboardSnapshot>.value(snapshot),
          ),
        ],
        child: const MyLifeOsApp(),
      ),
    );

    await tester.pump();
    expect(find.text("CURRENT ACTIVE TASK"), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
