import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class QuickActionItem {
  const QuickActionItem({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.route,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final String route;
}

class QuickActionSheet extends StatelessWidget {
  const QuickActionSheet({super.key});

  static const List<QuickActionItem> actions = [
    QuickActionItem(
      label: 'Complete Task / Manage Routine',
      subtitle: 'Today’s Fixed or Flexible schedule',
      icon: Icons.check_circle_outline,
      route: '/schedule',
    ),
    QuickActionItem(
      label: 'Start Study Timer',
      subtitle: 'Civil Engineering or Gov Exam session',
      icon: Icons.timer_outlined,
      route: '/study',
    ),
    QuickActionItem(
      label: 'Add Trading Record',
      subtitle: 'Log trade into 100-Trade Challenge',
      icon: Icons.candlestick_chart_outlined,
      route: '/trading',
    ),
    QuickActionItem(
      label: 'Record Chart Analysis',
      subtitle: 'SMC checklist (supports valid No-Trade)',
      icon: Icons.fact_check_outlined,
      route: '/trading',
    ),
    QuickActionItem(
      label: 'Add Journal Entry',
      subtitle: 'Daily review, trading lessons & priorities',
      icon: Icons.edit_note_outlined,
      route: '/journal',
    ),
    QuickActionItem(
      label: 'Create Assignment / Project',
      subtitle: 'College deadline, project or skill task',
      icon: Icons.assignment_add,
      route: '/college',
    ),
  ];

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => const QuickActionSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quick Actions',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            ...actions.map(
              (item) => ListTile(
                leading: Icon(item.icon),
                title: Text(item.label),
                subtitle: Text(item.subtitle),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  context.go(item.route);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
