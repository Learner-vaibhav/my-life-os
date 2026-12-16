import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

QueryExecutor openDefaultConnection() {
  return driftDatabase(name: 'my_life_os_db');
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase(openDefaultConnection());
  ref.onDispose(db.close);
  return db;
});
