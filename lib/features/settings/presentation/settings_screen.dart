import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/services/sync_service.dart';
import '../../../core/theme/theme_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final name = await ref
        .read(appDatabaseProvider)
        .getSetting('user_display_name', fallback: 'Personal Workspace');
    if (mounted) _nameCtrl.text = name;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final themeMode = ref.watch(themeModeProvider);
    final use24h = ref.watch(use24HourFormatProvider);
    final syncState = ref.watch(syncControllerProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('User Profile & Preferences',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _nameCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Profile / Workspace Name'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: () async {
                        await db.setSetting(
                          'user_display_name',
                          _nameCtrl.text.trim(),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Profile name saved.')),
                          );
                        }
                      },
                      child: const Text('Save'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Dark Mode'),
                  value: themeMode == ThemeMode.dark,
                  onChanged: (v) => ref
                      .read(themeModeProvider.notifier)
                      .setMode(v ? ThemeMode.dark : ThemeMode.light),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('24-Hour Time Format (04:00 – 23:00)'),
                  value: use24h,
                  onChanged: (v) =>
                      ref.read(use24HourFormatProvider.notifier).set24Hour(v),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cloud Synchronization (Supabase)',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(
                  syncState.isSupabaseConfigured
                      ? 'Supabase endpoint configured via --dart-define.'
                      : 'Offline Local Mode: Pass SUPABASE_URL and SUPABASE_ANON_KEY via --dart-define to enable cloud sync.',
                ),
                Text('Pending local outbox items: ${syncState.pendingOutboxCount}'),
                if (syncState.lastError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      syncState.lastError!,
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
                const SizedBox(height: 10),
                if (syncState.isSupabaseConfigured &&
                    syncState.authenticatedEmail == null) ...[
                  TextField(
                    controller: _emailCtrl,
                    decoration: const InputDecoration(labelText: 'Account Email'),
                  ),
                  TextField(
                    controller: _passwordCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password'),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilledButton(
                        onPressed: () async {
                          final err = await ref
                              .read(syncControllerProvider.notifier)
                              .signIn(_emailCtrl.text, _passwordCtrl.text);
                          if (err != null && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(err)),
                            );
                          }
                        },
                        child: const Text('Sign In & Sync'),
                      ),
                      OutlinedButton(
                        onPressed: () async {
                          final err = await ref
                              .read(syncControllerProvider.notifier)
                              .signUp(_emailCtrl.text, _passwordCtrl.text);
                          if (err != null && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(err)),
                            );
                          }
                        },
                        child: const Text('Create Account'),
                      ),
                    ],
                  ),
                ] else ...[
                  Wrap(
                    spacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: syncState.isSyncing
                            ? null
                            : () => ref
                                .read(syncControllerProvider.notifier)
                                .syncNow(),
                        icon: const Icon(Icons.sync),
                        label: Text(
                          syncState.isSyncing ? 'Syncing...' : 'Sync Now',
                        ),
                      ),
                      if (syncState.authenticatedEmail != null)
                        OutlinedButton(
                          onPressed: () => ref
                              .read(syncControllerProvider.notifier)
                              .signOut(),
                          child: Text('Sign Out (${syncState.authenticatedEmail})'),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Local Data Backup, Export & Restore',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                const Text(
                  'Export your complete SQLite database (habits, trades, 100-trade challenges, study progress, journals) to a portable JSON backup file or restore from an existing backup.',
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        final jsonStr = await db.exportFullBackupJson();
                        final dir = await getApplicationDocumentsDirectory();
                        final file = File(
                          '${dir.path}/my_life_os_backup_${DateTime.now().millisecondsSinceEpoch}.json',
                        );
                        await file.writeAsString(jsonStr);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Backup exported to: ${file.path}'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.download_outlined),
                      label: const Text('Export Full JSON Backup'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final res = await FilePicker.platform.pickFiles(
                          type: FileType.custom,
                          allowedExtensions: ['json'],
                        );
                        final path = res?.files.single.path;
                        if (path == null) return;
                        final raw = await File(path).readAsString();
                        final count = await db.importFullBackupJson(raw);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Restored $count records safely without duplicates.',
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.upload_file_outlined),
                      label: const Text('Import / Restore JSON'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: ListTile(
            title: const Text('Database & Version Status'),
            subtitle: const Text(
              'SQLite (Drift) Local-First Engine • Schema v${AppConstants.databaseSchemaVersion} • Privacy: Zero third-party analytics trackers',
            ),
            trailing: const Text('v${AppConstants.appVersion}'),
          ),
        ),
      ],
    );
  }
}
