import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leo_ai_assistant/features/tasks/presentation/controllers/tasks_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Root navigation shell preserving state across Chat, Tasks, Notes, and Settings.
class ShellScreen extends ConsumerWidget {
  const ShellScreen({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final openTaskCount = ref.watch(
      tasksControllerProvider.select((state) => state.openCount),
    );

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: _onDestinationSelected,
        destinations: <NavigationDestination>[
          const NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome_rounded),
            label: 'Leo',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: openTaskCount > 0,
              label: Text(openTaskCount > 99 ? '99+' : '$openTaskCount'),
              child: const Icon(Icons.check_circle_outline_rounded),
            ),
            selectedIcon: Badge(
              isLabelVisible: openTaskCount > 0,
              label: Text(openTaskCount > 99 ? '99+' : '$openTaskCount'),
              child: const Icon(Icons.check_circle_rounded),
            ),
            label: 'Tasks',
          ),
          const NavigationDestination(
            icon: Icon(Icons.sticky_note_2_outlined),
            selectedIcon: Icon(Icons.sticky_note_2_rounded),
            label: 'Notes',
          ),
          const NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
