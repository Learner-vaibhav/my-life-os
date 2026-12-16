import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';

class JournalScreen extends ConsumerStatefulWidget {
  const JournalScreen({super.key});

  @override
  ConsumerState<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends ConsumerState<JournalScreen> {
  String _selectedDateStr = AppDatabase.dateKey(DateTime.now());
  String _searchQuery = '';

  final _completedCtrl = TextEditingController();
  final _incompleteCtrl = TextEditingController();
  final _achievementsCtrl = TextEditingController();
  final _tradingCtrl = TextEditingController();
  final _studyCtrl = TextEditingController();
  final _mistakesCtrl = TextEditingController();
  final _distractionsCtrl = TextEditingController();
  final _prioritiesCtrl = TextEditingController();
  final _reviewCtrl = TextEditingController();
  int _energy = 3;
  int _mood = 3;
  String? _loadedForDate;

  void _populateFromJournal(DailyJournal? j) {
    if (_loadedForDate == _selectedDateStr) return;
    _loadedForDate = _selectedDateStr;
    _completedCtrl.text = j?.completedTasksSummary ?? '';
    _incompleteCtrl.text = j?.incompleteTasksSummary ?? '';
    _achievementsCtrl.text = j?.majorAchievements ?? '';
    _tradingCtrl.text = j?.tradingLessons ?? '';
    _studyCtrl.text = j?.studyProgressNotes ?? '';
    _mistakesCtrl.text = j?.mistakes ?? '';
    _distractionsCtrl.text = j?.distractions ?? '';
    _prioritiesCtrl.text = j?.tomorrowPriorities ?? '';
    _reviewCtrl.text = j?.dailyReviewReflection ?? '';
    _energy = j?.energyRating ?? 3;
    _mood = j?.moodRating ?? 3;
  }

  @override
  void dispose() {
    _completedCtrl.dispose();
    _incompleteCtrl.dispose();
    _achievementsCtrl.dispose();
    _tradingCtrl.dispose();
    _studyCtrl.dispose();
    _mistakesCtrl.dispose();
    _distractionsCtrl.dispose();
    _prioritiesCtrl.dispose();
    _reviewCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);

    return StreamBuilder<List<DailyJournal>>(
      stream: db.watchAllJournals(),
      builder: (context, snapshot) {
        final journals = snapshot.data ?? [];
        final current =
            journals.where((j) => j.journalDate == _selectedDateStr).firstOrNull;
        _populateFromJournal(current);

        final filteredArchive = journals.where((j) {
          if (_searchQuery.trim().isEmpty) return true;
          final q = _searchQuery.toLowerCase();
          return j.journalDate.contains(q) ||
              j.majorAchievements.toLowerCase().contains(q) ||
              j.tradingLessons.toLowerCase().contains(q) ||
              j.studyProgressNotes.toLowerCase().contains(q) ||
              j.mistakes.toLowerCase().contains(q) ||
              j.dailyReviewReflection.toLowerCase().contains(q);
        }).toList();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(
                  'Daily Journal & Review ($_selectedDateStr)',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        final blocks =
                            await db.watchScheduleForDate(_selectedDateStr).first;
                        final done = blocks
                            .where((b) => b.status == 'completed')
                            .map((b) => '• ${b.title}')
                            .join('\n');
                        final pending = blocks
                            .where((b) => b.status != 'completed')
                            .map((b) => '• ${b.title}')
                            .join('\n');
                        setState(() {
                          _completedCtrl.text = done;
                          _incompleteCtrl.text = pending;
                        });
                      },
                      icon: const Icon(Icons.sync_alt, size: 18),
                      label: const Text('Pull Tasks from Schedule'),
                    ),
                    FilledButton.icon(
                      onPressed: () async {
                        await db.upsertDailyJournal(
                          journalDate: _selectedDateStr,
                          completedTasksSummary: _completedCtrl.text.trim(),
                          incompleteTasksSummary: _incompleteCtrl.text.trim(),
                          majorAchievements: _achievementsCtrl.text.trim(),
                          tradingLessons: _tradingCtrl.text.trim(),
                          studyProgressNotes: _studyCtrl.text.trim(),
                          mistakes: _mistakesCtrl.text.trim(),
                          distractions: _distractionsCtrl.text.trim(),
                          energyRating: _energy,
                          moodRating: _mood,
                          tomorrowPriorities: _prioritiesCtrl.text.trim(),
                          dailyReviewReflection: _reviewCtrl.text.trim(),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Journal saved for $_selectedDateStr.'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Save Journal'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            value: _energy,
                            decoration: const InputDecoration(labelText: 'Energy Rating (1–5)'),
                            items: [1, 2, 3, 4, 5]
                                .map((e) => DropdownMenuItem(value: e, child: Text('$e / 5')))
                                .toList(),
                            onChanged: (v) => setState(() => _energy = v ?? 3),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            value: _mood,
                            decoration: const InputDecoration(labelText: 'Mood Rating (1–5)'),
                            items: [1, 2, 3, 4, 5]
                                .map((m) => DropdownMenuItem(value: m, child: Text('$m / 5')))
                                .toList(),
                            onChanged: (v) => setState(() => _mood = v ?? 3),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _completedCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: "Today's Completed Tasks"),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _incompleteCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Incomplete Tasks'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _achievementsCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Major Achievements'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _tradingCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Trading Lessons'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _studyCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Study Progress'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _mistakesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Mistakes'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _distractionsCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Distractions'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _prioritiesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: "Tomorrow's Priorities"),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _reviewCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: 'Daily Review & Reflection'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Historical Journal Archive & Search (${filteredArchive.length})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search past journals by keyword or date...',
              ),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
            const SizedBox(height: 10),
            ...filteredArchive.map(
              (j) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    title: Text(
                      '${j.journalDate} • Energy ${j.energyRating}/5 • Mood ${j.moodRating}/5',
                    ),
                    subtitle: Text(
                      j.majorAchievements.isNotEmpty
                          ? j.majorAchievements
                          : j.dailyReviewReflection,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => setState(() {
                      _selectedDateStr = j.journalDate;
                      _loadedForDate = null;
                    }),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
