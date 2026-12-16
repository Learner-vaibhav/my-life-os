import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/theme/app_colors.dart';

class CollegeScreen extends ConsumerStatefulWidget {
  const CollegeScreen({super.key});

  @override
  ConsumerState<CollegeScreen> createState() => _CollegeScreenState();
}

class _CollegeScreenState extends ConsumerState<CollegeScreen> {
  String _typeFilter = 'all';
  bool _onlyFreeSlotReady = false;

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);

    return StreamBuilder<List<CollegeItem>>(
      stream: db.watchCollegeItems(),
      builder: (context, snapshot) {
        final all = snapshot.data ?? [];
        final filtered = all.where((item) {
          if (_typeFilter != 'all' && item.itemType != _typeFilter) return false;
          if (_onlyFreeSlotReady && !item.usableInCollegeFreeSlot) return false;
          return true;
        }).toList();

        return Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showCollegeItemDialog(context, db),
            icon: const Icon(Icons.add),
            label: const Text('Add Item'),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _typeFilter == 'all',
                    onSelected: (_) => setState(() => _typeFilter = 'all'),
                  ),
                  ChoiceChip(
                    label: const Text('Assignments'),
                    selected: _typeFilter == 'assignment',
                    onSelected: (_) => setState(() => _typeFilter = 'assignment'),
                  ),
                  ChoiceChip(
                    label: const Text('Projects'),
                    selected: _typeFilter == 'project',
                    onSelected: (_) => setState(() => _typeFilter = 'project'),
                  ),
                  ChoiceChip(
                    label: const Text('Skill Tasks'),
                    selected: _typeFilter == 'skill',
                    onSelected: (_) => setState(() => _typeFilter = 'skill'),
                  ),
                  FilterChip(
                    label: const Text('Usable in College Free Time'),
                    selected: _onlyFreeSlotReady,
                    onSelected: (v) => setState(() => _onlyFreeSlotReady = v),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (filtered.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'No college assignments, structural projects, or skill tasks match this filter. Click "Add Item" to create one.',
                    ),
                  ),
                )
              else
                ...filtered.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Chip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(item.itemType.toUpperCase()),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    item.title,
                                    style: Theme.of(context).textTheme.titleMedium,
                                  ),
                                ),
                                Chip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(item.priority.toUpperCase()),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined, size: 18),
                                  onPressed: () => _showCollegeItemDialog(
                                    context,
                                    db,
                                    existing: item,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, size: 18),
                                  onPressed: () => db.deleteCollegeItem(item.id),
                                ),
                              ],
                            ),
                            if (item.courseOrProjectName.isNotEmpty)
                              Text('Course / Project: ${item.courseOrProjectName}'),
                            if (item.deadline != null)
                              Text(
                                'Deadline: ${DateFormat('dd MMM yyyy').format(item.deadline!)}',
                              ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: LinearProgressIndicator(
                                    value: item.progressPercent / 100.0,
                                    color: AppColors.collegeWork,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text('${item.progressPercent}% (${item.submissionStatus})'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 72),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showCollegeItemDialog(
    BuildContext context,
    AppDatabase db, {
    CollegeItem? existing,
  }) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final courseCtrl =
        TextEditingController(text: existing?.courseOrProjectName ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    var itemType = existing?.itemType ?? 'assignment';
    var priority = existing?.priority ?? 'medium';
    var status = existing?.submissionStatus ?? 'not_started';
    var progress = existing?.progressPercent ?? 0;
    var freeSlot = existing?.usableInCollegeFreeSlot ?? true;
    DateTime? deadline = existing?.deadline;
    final attachments = <String>[];

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'New College / Project Item' : 'Edit Item'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: itemType,
                    decoration: const InputDecoration(labelText: 'Type'),
                    items: const [
                      DropdownMenuItem(value: 'assignment', child: Text('Assignment')),
                      DropdownMenuItem(value: 'project', child: Text('Project')),
                      DropdownMenuItem(value: 'skill', child: Text('Skill Development')),
                    ],
                    onChanged: (v) => setDialogState(() => itemType = v ?? 'assignment'),
                  ),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Title'),
                  ),
                  TextField(
                    controller: courseCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Subject / Project Code (e.g. BTCVM711)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: priority,
                          decoration: const InputDecoration(labelText: 'Priority'),
                          items: const [
                            DropdownMenuItem(value: 'low', child: Text('Low')),
                            DropdownMenuItem(value: 'medium', child: Text('Medium')),
                            DropdownMenuItem(value: 'high', child: Text('High')),
                            DropdownMenuItem(value: 'critical', child: Text('Critical')),
                          ],
                          onChanged: (v) => setDialogState(() => priority = v ?? 'medium'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: status,
                          decoration: const InputDecoration(labelText: 'Status'),
                          items: const [
                            DropdownMenuItem(value: 'not_started', child: Text('Not Started')),
                            DropdownMenuItem(value: 'in_progress', child: Text('In Progress')),
                            DropdownMenuItem(value: 'submitted', child: Text('Submitted')),
                            DropdownMenuItem(value: 'completed', child: Text('Completed')),
                          ],
                          onChanged: (v) => setDialogState(() => status = v ?? 'not_started'),
                        ),
                      ),
                    ],
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      deadline == null
                          ? 'Set Deadline'
                          : 'Deadline: ${DateFormat('dd MMM yyyy').format(deadline!)}',
                    ),
                    trailing: const Icon(Icons.calendar_today, size: 18),
                    onTap: () async {
                      final d = await showDatePicker(
                        context: ctx,
                        initialDate: deadline ?? DateTime.now().add(const Duration(days: 3)),
                        firstDate: DateTime(2024),
                        lastDate: DateTime(2030),
                      );
                      if (d != null) setDialogState(() => deadline = d);
                    },
                  ),
                  Text('Progress: $progress%'),
                  Slider(
                    value: progress.toDouble(),
                    min: 0,
                    max: 100,
                    divisions: 20,
                    onChanged: (v) => setDialogState(() => progress = v.round()),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Usable during college free hours'),
                    value: freeSlot,
                    onChanged: (v) => setDialogState(() => freeSlot = v),
                  ),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(labelText: 'Notes'),
                  ),
                  const SizedBox(height: 8),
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
                    label: Text('Attachments (${attachments.length})'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                await db.upsertCollegeItem(
                  id: existing?.id,
                  itemType: itemType,
                  title: titleCtrl.text.trim(),
                  courseOrProjectName: courseCtrl.text.trim(),
                  deadline: deadline,
                  submissionStatus: status,
                  priority: priority,
                  progressPercent: progress,
                  usableInCollegeFreeSlot: freeSlot,
                  notes: notesCtrl.text.trim(),
                  attachmentPaths: attachments,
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
}
