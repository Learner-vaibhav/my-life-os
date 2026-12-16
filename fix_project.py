from pathlib import Path
import re

# 1. Habits screen
p = Path("lib/features/habits/presentation/habits_screen.dart")
s = p.read_text()
s = s.replace("DateFormat('E\ndd')", "DateFormat('E dd')")
p.write_text(s)

# 2. Journal screen
p = Path("lib/features/journal/presentation/journal_screen.dart")
s = p.read_text()
s = s.replace(".join('\n')", ".join('\\n')")
p.write_text(s)

# 3. Trading screen
p = Path("lib/features/trading/presentation/trading_screen.dart")
s = p.read_text()
s = s.replace(
    "${t.higherTimeframePoi}\nEntry:",
    "${t.higherTimeframePoi}\\nEntry:"
)
p.write_text(s)

# 4. Drift Value<String> corrections
p = Path("lib/core/database/app_database.dart")
s = p.read_text()
s = re.sub(
    r"description: ('[^']*'),",
    r"description: const Value(\1),",
    s
)
p.write_text(s)

# 5. Correct widget test
Path("test/widget_test.dart").write_text("""
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_os/core/constants/app_constants.dart';
import 'package:my_life_os/core/database/app_database.dart';
import 'package:my_life_os/core/database/database_provider.dart';
import 'package:my_life_os/main.dart';

void main() {
  testWidgets('MY LIFE OS launches successfully',
      (WidgetTester tester) async {
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const MyLifeOsApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text(AppConstants.appName), findsOneWidget);

    await db.close();
  });
}
""")

print("MY LIFE OS: targeted corrections applied.")
