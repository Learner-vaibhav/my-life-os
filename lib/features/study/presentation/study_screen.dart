import 'dart:async';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

class StudyScreen extends ConsumerStatefulWidget {
  const StudyScreen({super.key});

  @override
  ConsumerState<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends ConsumerState<StudyScreen> {
  int _workspaceIndex = 0; // 0 = Civil Engineering, 1 = Gov Exam Prep

  // Built-in Live Study Session Timer
  Timer? _ticker;
  int _elapsedSeconds = 0;
  bool _isRunning = false;
  bool _isRevisionSession = false;

  void _toggleTimer() {
    if (_isRunning) {
      _ticker?.cancel();
      setState(() => _isRunning = false);
    } else {
      setState(() => _isRunning = true);
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _elapsedSeconds++);
      });
    }
  }

  Future<void> _saveTimerSession(AppDatabase db) async {
    _ticker?.cancel();
    final mins = (_elapsedSeconds / 60).ceil().clamp(1, 600);
    await db.logStudySession(
      workspaceType: _workspaceIndex == 0 ? 'civil_engineering' : 'gov_exam',
      durationMinutes: mins,
      isRevision: _isRevisionSession,
      notes: 'Logged via Study Timer',
    );
    setState(() {
      _isRunning = false;
      _elapsedSeconds = 0;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved $mins min study session.')),
      );
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _formatClock(int sec) {
    final h = (sec ~/ 3600).toString().padLeft(2, '0');
    final m = ((sec % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          color: Theme.of(context).colorScheme.surface,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(
                    value: 0,
                    icon: Icon(Icons.architecture, size: 18),
                    label: Text('Civil Engineering'),
                  ),
                  ButtonSegment(
                    value: 1,
                    icon: Icon(Icons.account_balance_outlined, size: 18),
                    label: Text('Government Exam Prep'),
                  ),
                ],
                selected: {_workspaceIndex},
                onSelectionChanged: (s) =>
                    setState(() => _workspaceIndex = s.first),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _formatClock(_elapsedSeconds),
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.merge(AppTypography.tabularMetric),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Revision'),
                    selected: _isRevisionSession,
                    onSelected: (v) => setState(() => _isRevisionSession = v),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    onPressed: _toggleTimer,
                    icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
                    label: Text(_isRunning ? 'Pause' : 'Start'),
                  ),
                  if (_elapsedSeconds > 0) ...[
                    const SizedBox(width: 6),
                    FilledButton(
                      onPressed: () => _saveTimerSession(db),
                      child: const Text('Log Session'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: _workspaceIndex == 0
              ? const _CivilEngineeringWorkspace()
              : const _GovExamWorkspace(),
        ),
      ],
    );
  }
}

class _CivilEngineeringWorkspace extends ConsumerWidget {
  const _CivilEngineeringWorkspace();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(appDatabaseProvider);

    return StreamBuilder<List<StudySubject>>(
      stream: db.watchCivilSubjects(),
      builder: (context, subSnap) {
        final subjects = subSnap.data ?? [];
        return StreamBuilder<List<StudyChapter>>(
          stream: db.watchCivilChapters(),
          builder: (context, chSnap) {
            final chapters = chSnap.data ?? [];
            return StreamBuilder<List<StudyTopic>>(
              stream: db.watchCivilTopics(),
              builder: (context, topSnap) {
                final topics = topSnap.data ?? [];
                final completedCount =
                    topics.where((t) => t.status == 'completed').length;
                final overallPct = topics.isEmpty
                    ? 0.0
                    : (completedCount / topics.length) * 100.0;

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Civil Engineering Syllabus: ${overallPct.toStringAsFixed(1)}% ($completedCount/${topics.length} topics)',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: () => _showAddSubjectDialog(context, db),
                          icon: const Icon(Icons.add),
                          label: const Text('Add Subject'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (subjects.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Text(
                            'No Civil Engineering subjects added yet. Click "Add Subject" (e.g. Structural Analysis, RCC Design, Geotechnical Engineering) to organize chapters and topics.',
                          ),
                        ),
                      )
                    else
                      ...subjects.map((sub) {
                        final subChapters = chapters
                            .where((c) => c.subjectId == sub.id)
                            .toList();
                        final subTopics = topics
                            .where((t) => t.subjectId == sub.id)
                            .toList();
                        final subDone = subTopics
                            .where((t) => t.status == 'completed')
                            .length;
                        final subRatio = subTopics.isEmpty
                            ? 0.0
                            : subDone / subTopics.length;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Card(
                            child: ExpansionTile(
                              title: Text(
                                '${sub.code.isNotEmpty ? "[${sub.code}] " : ""}${sub.name}',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Progress: ${(subRatio * 100).toStringAsFixed(0)}% ($subDone/${subTopics.length} topics) • Daily target: ${sub.dailyTargetMinutes}m',
                                  ),
                                  const SizedBox(height: 4),
                                  LinearProgressIndicator(
                                    value: subRatio,
                                    color: AppColors.civilStudy,
                                  ),
                                ],
                              ),
                              trailing: FilledButton.tonal(
                                onPressed: () =>
                                    _showAddChapterDialog(context, db, sub.id),
                                child: const Text('+ Chapter'),
                              ),
                              children: subChapters.map((ch) {
                                final chTopics = subTopics
                                    .where((t) => t.chapterId == ch.id)
                                    .toList();
                                return Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Ch ${ch.chapterNumber}: ${ch.title}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall,
                                          ),
                                          TextButton(
                                            onPressed: () => _showAddTopicDialog(
                                              context,
                                              db,
                                              sub.id,
                                              ch.id,
                                            ),
                                            child: const Text('+ Topic'),
                                          ),
                                        ],
                                      ),
                                      ...chTopics.map((tp) {
                                        return ListTile(
                                          dense: true,
                                          title: Text(tp.title),
                                          subtitle: Text(
                                            'Status: ${tp.status.toUpperCase()} • Revisions: ${tp.revisionCount}',
                                          ),
                                          trailing: Wrap(
                                            spacing: 4,
                                            children: [
                                              OutlinedButton(
                                                onPressed: () {
                                                  final next = tp.status == 'pending'
                                                      ? 'in_progress'
                                                      : (tp.status == 'in_progress'
                                                          ? 'completed'
                                                          : 'pending');
                                                  db.updateCivilTopicStatus(
                                                      tp.id, next);
                                                },
                                                child: Text(tp.status),
                                              ),
                                              IconButton(
                                                tooltip: 'Log Revision (+1)',
                                                icon: const Icon(Icons.repeat, size: 18),
                                                onPressed: () =>
                                                    db.updateCivilTopicStatus(
                                                  tp.id,
                                                  tp.status,
                                                  incrementRevision: true,
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        );
                      }),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _showAddSubjectDialog(BuildContext context, AppDatabase db) async {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final targetCtrl = TextEditingController(text: '180');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Civil Engineering Subject'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(labelText: 'Subject Code (Optional)'),
            ),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Subject Name'),
            ),
            TextField(
              controller: targetCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Daily Target (Minutes)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              await db.addCivilSubject(
                code: codeCtrl.text.trim(),
                name: nameCtrl.text.trim(),
                dailyTargetMinutes: int.tryParse(targetCtrl.text) ?? 180,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddChapterDialog(
    BuildContext context,
    AppDatabase db,
    String subjectId,
  ) async {
    final titleCtrl = TextEditingController();
    final numCtrl = TextEditingController(text: '1');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Chapter'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: numCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Chapter Number'),
            ),
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Chapter Title'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (titleCtrl.text.trim().isEmpty) return;
              await db.addCivilChapter(
                subjectId: subjectId,
                title: titleCtrl.text.trim(),
                chapterNumber: int.tryParse(numCtrl.text) ?? 1,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddTopicDialog(
    BuildContext context,
    AppDatabase db,
    String subjectId,
    String chapterId,
  ) async {
    final titleCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final attachments = <String>[];

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Syllabus Topic'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Topic Name'),
              ),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Formula / Notes'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final res = await FilePicker.platform.pickFiles(allowMultiple: true);
                  if (res != null) {
                    setDialogState(() {
                      attachments.addAll(res.paths.whereType<String>());
                    });
                  }
                },
                icon: const Icon(Icons.attach_file, size: 18),
                label: Text('Attach PDF / Notes (${attachments.length})'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                await db.addCivilTopic(
                  subjectId: subjectId,
                  chapterId: chapterId,
                  title: titleCtrl.text.trim(),
                  notes: notesCtrl.text.trim(),
                  attachmentPaths: attachments,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Add Topic'),
            ),
          ],
        ),
      ),
    );
  }
}

class _GovExamWorkspace extends ConsumerStatefulWidget {
  const _GovExamWorkspace();

  @override
  ConsumerState<_GovExamWorkspace> createState() => _GovExamWorkspaceState();
}

class _GovExamWorkspaceState extends ConsumerState<_GovExamWorkspace> {
  String? _selectedExamId;
  bool _onlyWeakTopics = false;

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);

    return StreamBuilder<List<GovExam>>(
      stream: db.watchGovExams(),
      builder: (context, exSnap) {
        final exams = exSnap.data ?? [];
        final activeExam = exams.isEmpty
            ? null
            : exams.firstWhere(
                (e) => e.id == _selectedExamId,
                orElse: () => exams.first,
              );

        return StreamBuilder<List<GovExamSubject>>(
          stream: db.watchGovExamSubjects(),
          builder: (context, subSnap) {
            final allSubjects = subSnap.data ?? [];
            return StreamBuilder<List<GovExamTopic>>(
              stream: db.watchGovExamTopics(),
              builder: (context, topSnap) {
                final allTopics = topSnap.data ?? [];
                return StreamBuilder<List<GovMockTest>>(
                  stream: db.watchGovMockTests(),
                  builder: (context, testSnap) {
                    final allTests = testSnap.data ?? [];

                    final examSubjects = activeExam == null
                        ? <GovExamSubject>[]
                        : allSubjects
                            .where((s) => s.examId == activeExam.id)
                            .toList();
                    final examTopics = activeExam == null
                        ? <GovExamTopic>[]
                        : allTopics
                            .where((t) =>
                                t.examId == activeExam.id &&
                                (!_onlyWeakTopics || t.isWeakTopic))
                            .toList();
                    final examTests = activeExam == null
                        ? <GovMockTest>[]
                        : allTests
                            .where((m) => m.examId == activeExam.id)
                            .toList();

                    return ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            if (exams.isNotEmpty)
                              DropdownButton<String>(
                                value: activeExam!.id,
                                items: exams
                                    .map((e) => DropdownMenuItem(
                                          value: e.id,
                                          child: Text(e.examName),
                                        ))
                                    .toList(),
                                onChanged: (v) =>
                                    setState(() => _selectedExamId = v),
                              ),
                            Wrap(
                              spacing: 8,
                              children: [
                                FilledButton.icon(
                                  onPressed: () =>
                                      _showCreateExamDialog(context, db),
                                  icon: const Icon(Icons.add),
                                  label: const Text('New Gov Exam'),
                                ),
                                if (activeExam != null) ...[
                                  FilledButton.tonal(
                                    onPressed: () => _showAddGovSubjectTopic(
                                      context,
                                      db,
                                      activeExam.id,
                                      examSubjects,
                                    ),
                                    child: const Text('+ Subject / Topic'),
                                  ),
                                  OutlinedButton(
                                    onPressed: () => _showRecordMockTestDialog(
                                      context,
                                      db,
                                      activeExam.id,
                                    ),
                                    child: const Text('+ Mock Test'),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (activeExam == null)
                          const Card(
                            child: Padding(
                              padding: EdgeInsets.all(20),
                              child: Text(
                                'Independent Government Exam Workspace. Click "New Gov Exam" (e.g. GATE Civil, MPSC Civil Services, SSC JE) to track syllabus, weak topics, revisions, and mock test scores separately from college subjects.',
                              ),
                            ),
                          )
                        else ...[
                          Row(
                            children: [
                              FilterChip(
                                label: const Text('Show Weak Topics Only'),
                                selected: _onlyWeakTopics,
                                onSelected: (v) =>
                                    setState(() => _onlyWeakTopics = v),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Syllabus & Weak-Topic Tracker (${examTopics.length})',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 8),
                                  if (examTopics.isEmpty)
                                    const Text('No topics added yet.')
                                  else
                                    ...examTopics.map((tp) {
                                      return ListTile(
                                        dense: true,
                                        title: Text(tp.title),
                                        subtitle: Text(
                                          'Status: ${tp.status} • Revisions: ${tp.revisionCount}',
                                        ),
                                        trailing: Wrap(
                                          spacing: 6,
                                          children: [
                                            FilterChip(
                                              label: const Text('Weak'),
                                              selected: tp.isWeakTopic,
                                              onSelected: (w) => db.updateGovTopic(
                                                topicId: tp.id,
                                                isWeakTopic: w,
                                              ),
                                            ),
                                            OutlinedButton(
                                              onPressed: () {
                                                final next = tp.status == 'pending'
                                                    ? 'in_progress'
                                                    : (tp.status == 'in_progress'
                                                        ? 'completed'
                                                        : 'pending');
                                                db.updateGovTopic(
                                                  topicId: tp.id,
                                                  status: next,
                                                );
                                              },
                                              child: Text(tp.status),
                                            ),
                                            IconButton(
                                              tooltip: 'Revise (+1)',
                                              icon: const Icon(Icons.repeat, size: 18),
                                              onPressed: () => db.updateGovTopic(
                                                topicId: tp.id,
                                                incrementRevision: true,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Mock Test Records (${examTests.length})',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 8),
                                  if (examTests.isEmpty)
                                    const Text('No mock tests logged yet.')
                                  else
                                    ...examTests.map(
                                      (m) => ListTile(
                                        dense: true,
                                        title: Text(m.testTitle),
                                        subtitle: Text(
                                          '${DateFormat('dd MMM yyyy').format(m.testDate)} • Weak areas: ${m.weakAreasNotes}',
                                        ),
                                        trailing: Text(
                                          '${m.scoreObtained}/${m.maxScore} (${m.accuracyPercent.toStringAsFixed(1)}%)',
                                          style: AppTypography.tabularMetric,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _showCreateExamDialog(BuildContext context, AppDatabase db) async {
    final nameCtrl = TextEditingController();
    final targetCtrl = TextEditingController(text: '120');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Government Exam Workspace'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Exam Name (e.g. GATE Civil / MPSC / SSC JE)',
              ),
            ),
            TextField(
              controller: targetCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Daily Target (Minutes)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              final id = await db.createGovExam(
                examName: nameCtrl.text.trim(),
                dailyTargetMinutes: int.tryParse(targetCtrl.text) ?? 120,
              );
              setState(() => _selectedExamId = id);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddGovSubjectTopic(
    BuildContext context,
    AppDatabase db,
    String examId,
    List<GovExamSubject> existingSubjects,
  ) async {
    final subCtrl = TextEditingController();
    final topCtrl = TextEditingController();
    var isWeak = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Exam Subject & Topic'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: subCtrl,
                decoration: const InputDecoration(labelText: 'Subject Name'),
              ),
              TextField(
                controller: topCtrl,
                decoration: const InputDecoration(labelText: 'Topic Name'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Flag as Weak Topic'),
                value: isWeak,
                onChanged: (v) => setDialogState(() => isWeak = v ?? false),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (subCtrl.text.trim().isEmpty ||
                    topCtrl.text.trim().isEmpty) {
                  return;
                }
                final subId = await db.addGovExamSubject(
                  examId: examId,
                  name: subCtrl.text.trim(),
                );
                await db.addGovExamTopic(
                  examId: examId,
                  examSubjectId: subId,
                  title: topCtrl.text.trim(),
                  isWeakTopic: isWeak,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showRecordMockTestDialog(
    BuildContext context,
    AppDatabase db,
    String examId,
  ) async {
    final titleCtrl = TextEditingController();
    final scoreCtrl = TextEditingController();
    final maxCtrl = TextEditingController(text: '100');
    final weakCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Record Mock Test'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Mock Test Name'),
            ),
            TextField(
              controller: scoreCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Marks Obtained'),
            ),
            TextField(
              controller: maxCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Maximum Marks'),
            ),
            TextField(
              controller: weakCtrl,
              decoration: const InputDecoration(labelText: 'Weak Areas Noted'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (titleCtrl.text.trim().isEmpty) return;
              await db.recordGovMockTest(
                examId: examId,
                testTitle: titleCtrl.text.trim(),
                testDate: DateTime.now(),
                scoreObtained: double.tryParse(scoreCtrl.text) ?? 0.0,
                maxScore: double.tryParse(maxCtrl.text) ?? 100.0,
                weakAreasNotes: weakCtrl.text.trim(),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save Test'),
          ),
        ],
      ),
    );
  }
}
