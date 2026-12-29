import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leo_ai_assistant/features/tasks/presentation/controllers/tasks_controller.dart';
import 'package:leo_ai_assistant/l10n/app_localizations.dart';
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
    final l10n = AppLocalizations.of(context);
    final openTaskCount = ref.watch(
      tasksControllerProvider.select((state) => state.openCount),
    );

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: _onDestinationSelected,
        destinations: <NavigationDestination>[
          NavigationDestination(
            icon: const Icon(Icons.auto_awesome_outlined),
            selectedIcon: const Icon(Icons.auto_awesome_rounded),
            label: l10n.navLeo,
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
            label: l10n.navTasks,
          ),
          NavigationDestination(
            icon: const Icon(Icons.sticky_note_2_outlined),
            selectedIcon: const Icon(Icons.sticky_note_2_rounded),
            label: l10n.navNotes,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings_rounded),
            label: l10n.navSettings,
          ),
        ],
      ),
    );
  }
}
