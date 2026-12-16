import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env_config.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';

class SyncStatusState {
  const SyncStatusState({
    required this.isOnline,
    required this.isSupabaseConfigured,
    required this.authenticatedEmail,
    required this.pendingOutboxCount,
    required this.isSyncing,
    this.lastSyncAt,
    this.lastError,
  });

  final bool isOnline;
  final bool isSupabaseConfigured;
  final String? authenticatedEmail;
  final int pendingOutboxCount;
  final bool isSyncing;
  final DateTime? lastSyncAt;
  final String? lastError;

  SyncStatusState copyWith({
    bool? isOnline,
    String? authenticatedEmail,
    int? pendingOutboxCount,
    bool? isSyncing,
    DateTime? lastSyncAt,
    String? lastError,
  }) {
    return SyncStatusState(
      isOnline: isOnline ?? this.isOnline,
      isSupabaseConfigured: isSupabaseConfigured,
      authenticatedEmail: authenticatedEmail ?? this.authenticatedEmail,
      pendingOutboxCount: pendingOutboxCount ?? this.pendingOutboxCount,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      lastError: lastError,
    );
  }
}

class SyncController extends Notifier<SyncStatusState> {
  @override
  SyncStatusState build() {
    final configured = EnvConfig.isSupabaseConfigured;
    final userEmail = configured
        ? Supabase.instance.client.auth.currentUser?.email
        : null;
    Future.microtask(refreshStatus);
    return SyncStatusState(
      isOnline: true,
      isSupabaseConfigured: configured,
      authenticatedEmail: userEmail,
      pendingOutboxCount: 0,
      isSyncing: false,
    );
  }

  AppDatabase get _db => ref.read(appDatabaseProvider);

  Future<void> refreshStatus() async {
    final conn = await Connectivity().checkConnectivity();
    final online = !conn.contains(ConnectivityResult.none);
    final outbox = await _db.select(_db.syncOutbox).get();
    final email = EnvConfig.isSupabaseConfigured
        ? Supabase.instance.client.auth.currentUser?.email
        : null;

    state = state.copyWith(
      isOnline: online,
      authenticatedEmail: email,
      pendingOutboxCount: outbox.length,
    );
  }

  Future<String?> signIn(String email, String password) async {
    if (!EnvConfig.isSupabaseConfigured) {
      return 'Supabase keys not configured via --dart-define.';
    }
    try {
      final res = await Supabase.instance.client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      state = state.copyWith(authenticatedEmail: res.user?.email);
      await syncNow();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> signUp(String email, String password) async {
    if (!EnvConfig.isSupabaseConfigured) {
      return 'Supabase keys not configured via --dart-define.';
    }
    try {
      final res = await Supabase.instance.client.auth.signUp(
        email: email.trim(),
        password: password,
      );
      state = state.copyWith(authenticatedEmail: res.user?.email);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> signOut() async {
    if (!EnvConfig.isSupabaseConfigured) return;
    await Supabase.instance.client.auth.signOut();
    state = SyncStatusState(
      isOnline: state.isOnline,
      isSupabaseConfigured: state.isSupabaseConfigured,
      authenticatedEmail: null,
      pendingOutboxCount: state.pendingOutboxCount,
      isSyncing: false,
    );
  }

  Future<void> syncNow() async {
    await refreshStatus();
    if (!state.isOnline) {
      state = state.copyWith(
        lastError: 'Offline: changes remain safely queued in local SQLite.',
      );
      return;
    }
    if (!EnvConfig.isSupabaseConfigured) {
      state = state.copyWith(
        lastError: 'Local-Only Mode: Supabase URL/Anon Key not supplied.',
      );
      return;
    }
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      state = state.copyWith(
        lastError: 'Sign in to your account to sync local records to cloud.',
      );
      return;
    }

    state = state.copyWith(isSyncing: true, lastError: null);
    try {
      final client = Supabase.instance.client;
      final outboxItems = await _db.select(_db.syncOutbox).get();

      for (final item in outboxItems) {
        if (item.operation == 'delete') {
          await client
              .from(item.targetTable)
              .update({'deleted_at': DateTime.now().toIso8601String()})
              .eq('id', item.recordId)
              .eq('user_id', user.id);
        }
        await (_db.delete(_db.syncOutbox)
              ..where((t) => t.seq.equals(item.seq)))
            .go();
      }

      // Push full local snapshots using Last-Write-Wins upsert on UUID primary keys
      final habitsList = await _db.select(_db.habits).get();
      if (habitsList.isNotEmpty) {
        await client.from('habits').upsert(
              habitsList
                  .map((h) => {
                        'id': h.id,
                        'user_id': user.id,
                        'name': h.name,
                        'category': h.category,
                        'description': h.description,
                        'target_days_per_week': h.targetDaysPerWeek,
                        'sort_order': h.sortOrder,
                        'is_default': h.isDefault,
                        'is_archived': h.isArchived,
                        'updated_at': h.updatedAt.toIso8601String(),
                      })
                  .toList(),
            );
      }

      final tradesList = await _db.select(_db.trades).get();
      if (tradesList.isNotEmpty) {
        await client.from('trades').upsert(
              tradesList
                  .map((tr) => {
                        'id': tr.id,
                        'user_id': user.id,
                        'challenge_id': tr.challengeId,
                        'trade_number': tr.tradeNumber,
                        'trade_date': tr.tradeDate.toIso8601String(),
                        'instrument': tr.instrument,
                        'session': tr.session,
                        'strategy': tr.strategy,
                        'higher_timeframe_bias': tr.higherTimeframeBias,
                        'higher_timeframe_poi': tr.higherTimeframePoi,
                        'entry_price': tr.entryPrice,
                        'stop_loss': tr.stopLoss,
                        'take_profit': tr.takeProfit,
                        'planned_rr': tr.plannedRr,
                        'outcome': tr.outcome,
                        'realized_r': tr.realizedR,
                        'entry_notes': tr.entryNotes,
                        'exit_notes': tr.exitNotes,
                        'mistakes': tr.mistakes,
                        'lessons': tr.lessons,
                        'updated_at': tr.updatedAt.toIso8601String(),
                      })
                  .toList(),
            );
      }

      final journalsList = await _db.select(_db.dailyJournals).get();
      if (journalsList.isNotEmpty) {
        await client.from('daily_journals').upsert(
              journalsList
                  .map((j) => {
                        'id': j.id,
                        'user_id': user.id,
                        'journal_date': j.journalDate,
                        'completed_tasks_summary': j.completedTasksSummary,
                        'incomplete_tasks_summary': j.incompleteTasksSummary,
                        'major_achievements': j.majorAchievements,
                        'trading_lessons': j.tradingLessons,
                        'study_progress_notes': j.studyProgressNotes,
                        'mistakes': j.mistakes,
                        'distractions': j.distractions,
                        'energy_rating': j.energyRating,
                        'mood_rating': j.moodRating,
                        'tomorrow_priorities': j.tomorrowPriorities,
                        'daily_review_reflection': j.dailyReviewReflection,
                        'updated_at': j.updatedAt.toIso8601String(),
                      })
                  .toList(),
            );
      }

      await refreshStatus();
      state = state.copyWith(
        isSyncing: false,
        lastSyncAt: DateTime.now(),
        lastError: null,
      );
    } catch (e) {
      state = state.copyWith(
        isSyncing: false,
        lastError: 'Sync paused: $e',
      );
    }
  }
}

final syncControllerProvider =
    NotifierProvider<SyncController, SyncStatusState>(SyncController.new);
