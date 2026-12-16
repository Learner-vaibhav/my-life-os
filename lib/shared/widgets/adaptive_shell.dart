import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/env_config.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/theme_provider.dart';
import 'quick_action_sheet.dart';

class NavDestinationSpec {
  const NavDestinationSpec({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.route,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String route;
}

class AdaptiveShell extends ConsumerWidget {
  const AdaptiveShell({
    super.key,
    required this.currentPath,
    required this.child,
  });

  final String currentPath;
  final Widget child;

  static const List<NavDestinationSpec> destinations = [
    NavDestinationSpec(
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
      route: '/',
    ),
    NavDestinationSpec(
      label: 'Schedule',
      icon: Icons.schedule_outlined,
      selectedIcon: Icons.schedule,
      route: '/schedule',
    ),
    NavDestinationSpec(
      label: 'Habits',
      icon: Icons.track_changes_outlined,
      selectedIcon: Icons.track_changes,
      route: '/habits',
    ),
    NavDestinationSpec(
      label: 'Trading Lab',
      icon: Icons.candlestick_chart_outlined,
      selectedIcon: Icons.candlestick_chart,
      route: '/trading',
    ),
    NavDestinationSpec(
      label: 'Study',
      icon: Icons.menu_book_outlined,
      selectedIcon: Icons.menu_book,
      route: '/study',
    ),
    NavDestinationSpec(
      label: 'College',
      icon: Icons.engineering_outlined,
      selectedIcon: Icons.engineering,
      route: '/college',
    ),
    NavDestinationSpec(
      label: 'Fitness',
      icon: Icons.fitness_center_outlined,
      selectedIcon: Icons.fitness_center,
      route: '/fitness',
    ),
    NavDestinationSpec(
      label: 'Journal',
      icon: Icons.book_outlined,
      selectedIcon: Icons.book,
      route: '/journal',
    ),
    NavDestinationSpec(
      label: 'Analytics',
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights,
      route: '/analytics',
    ),
    NavDestinationSpec(
      label: 'Settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
      route: '/settings',
    ),
  ];

  int get _selectedIndex {
    final idx = destinations.indexWhere((d) => d.route == currentPath);
    return idx < 0 ? 0 : idx;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 900;
    final themeMode = ref.watch(themeModeProvider);

    if (isDesktop) {
      return Scaffold(
        body: Row(
          children: [
            Container(
              width: 236,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border(
                  right: BorderSide(color: Theme.of(context).dividerColor),
                ),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.hub_outlined,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            AppConstants.appName,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: FilledButton.icon(
                      onPressed: () => QuickActionSheet.show(context),
                      icon: const Icon(Icons.bolt, size: 18),
                      label: const Text('Quick Action'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(40),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Divider(),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      itemCount: destinations.length,
                      itemBuilder: (context, index) {
                        final item = destinations[index];
                        final selected = index == _selectedIndex;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: ListTile(
                            dense: true,
                            selected: selected,
                            leading: Icon(
                              selected ? item.selectedIcon : item.icon,
                              size: 20,
                            ),
                            title: Text(item.label),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            onTap: () => context.go(item.route),
                          ),
                        );
                      },
                    ),
                  ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(
                          EnvConfig.isSupabaseConfigured
                              ? Icons.cloud_done_outlined
                              : Icons.offline_pin_outlined,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            EnvConfig.isSupabaseConfigured
                                ? 'Local-First + Cloud'
                                : 'Offline Local Mode',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Toggle Light/Dark Theme',
                          icon: Icon(
                            themeMode == ThemeMode.dark
                                ? Icons.light_mode_outlined
                                : Icons.dark_mode_outlined,
                            size: 18,
                          ),
                          onPressed: () =>
                              ref.read(themeModeProvider.notifier).toggle(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      );
    }

    final mobilePrimary = destinations.take(5).toList();
    final mobileIndex = _selectedIndex < 5 ? _selectedIndex : 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(destinations[_selectedIndex].label),
        actions: [
          IconButton(
            tooltip: 'Quick Actions',
            icon: const Icon(Icons.bolt),
            onPressed: () => QuickActionSheet.show(context),
          ),
          IconButton(
            tooltip: 'Toggle Theme',
            icon: Icon(
              themeMode == ThemeMode.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
          ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.hub_outlined),
                title: const Text(AppConstants.appName),
                subtitle: Text(
                  EnvConfig.isSupabaseConfigured
                      ? 'Local-First + Cloud Sync'
                      : 'Offline Local Storage Active',
                ),
              ),
              const Divider(),
              Expanded(
                child: ListView.builder(
                  itemCount: destinations.length,
                  itemBuilder: (context, index) {
                    final item = destinations[index];
                    return ListTile(
                      selected: index == _selectedIndex,
                      leading: Icon(
                        index == _selectedIndex ? item.selectedIcon : item.icon,
                      ),
                      title: Text(item.label),
                      onTap: () {
                        Navigator.of(context).pop();
                        context.go(item.route);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: mobileIndex,
        onDestinationSelected: (idx) => context.go(mobilePrimary[idx].route),
        destinations: mobilePrimary
            .map(
              (d) => NavigationDestination(
                icon: Icon(d.icon),
                selectedIcon: Icon(d.selectedIcon),
                label: d.label,
              ),
            )
            .toList(),
      ),
    );
  }
}
