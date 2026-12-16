import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';

final liveClockProvider = StreamProvider<DateTime>((ref) async* {
  yield DateTime.now();
  await for (final _ in Stream<void>.periodic(const Duration(seconds: 1))) {
    yield DateTime.now();
  }
});

final dashboardSnapshotProvider = StreamProvider<DashboardSnapshot>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final todayStr = AppDatabase.dateKey(DateTime.now());
  return db.watchDashboardSnapshot(todayStr);
});

class ActiveTaskResolution {
  const ActiveTaskResolution({
    required this.activeBlock,
    required this.nextBlock,
  });

  final DailyScheduleBlock? activeBlock;
  final DailyScheduleBlock? nextBlock;
}

ActiveTaskResolution resolveActiveAndNextBlocks(
  List<DailyScheduleBlock> blocks,
  DateTime now,
) {
  final nowMinutes = now.hour * 60 + now.minute;
  DailyScheduleBlock? active;
  DailyScheduleBlock? next;

  for (final block in blocks) {
    if (nowMinutes >= block.startMinutes && nowMinutes < block.endMinutes) {
      active = block;
    } else if (block.startMinutes > nowMinutes && next == null) {
      next = block;
    }
  }
  return ActiveTaskResolution(activeBlock: active, nextBlock: next);
}

String formatMinutesOfDay(int totalMinutes) {
  final normalized = totalMinutes % 1440;
  final h = (normalized ~/ 60).toString().padLeft(2, '0');
  final m = (normalized % 60).toString().padLeft(2, '0');
  return '$h:$m';
}
