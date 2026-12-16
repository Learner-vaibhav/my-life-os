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
  testWidgets('MY LIFE OS launches successfully',
      (WidgetTester tester) async {
    final db = AppDatabase(NativeDatabase.memory());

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

    await tester.pump();

    expect(find.text('CURRENT ACTIVE TASK'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await db.close();
  });
}
