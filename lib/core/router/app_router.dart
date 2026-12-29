import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leo_ai_assistant/features/chat/presentation/screens/chat_screen.dart';
import 'package:leo_ai_assistant/features/home/presentation/shell_screen.dart';
import 'package:leo_ai_assistant/features/notes/presentation/screens/notes_screen.dart';
import 'package:leo_ai_assistant/features/onboarding/presentation/onboarding_screen.dart';
import 'package:leo_ai_assistant/features/settings/presentation/controllers/settings_controller.dart';
import 'package:leo_ai_assistant/features/settings/presentation/screens/settings_screen.dart';
import 'package:leo_ai_assistant/features/splash/presentation/splash_screen.dart';
import 'package:leo_ai_assistant/features/tasks/presentation/screens/tasks_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Named route paths shared across the app.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String chat = '/chat';
  static const String tasks = '/tasks';
  static const String notes = '/notes';
  static const String settings = '/settings';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final onboardingNotifier = ValueNotifier<bool>(
    ref.read(settingsControllerProvider).hasCompletedOnboarding,
  );

  ref.listen<bool>(
    settingsControllerProvider.select((s) => s.hasCompletedOnboarding),
    (_, next) {
      onboardingNotifier.value = next;
    },
  );

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    refreshListenable: onboardingNotifier,
    initialLocation: AppRoutes.splash,
    redirect: (context, state) {
      final location = state.matchedLocation;
      if (location == AppRoutes.splash) {
        return null;
      }
      final hasCompleted = onboardingNotifier.value;
      final isOnboarding = location == AppRoutes.onboarding;
      if (!hasCompleted && !isOnboarding) {
        return AppRoutes.onboarding;
      }
      if (hasCompleted && isOnboarding) {
        return AppRoutes.chat;
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return ShellScreen(navigationShell: navigationShell);
        },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.chat,
                name: 'chat',
                builder: (context, state) => const ChatScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.tasks,
                name: 'tasks',
                builder: (context, state) => const TasksScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.notes,
                name: 'notes',
                builder: (context, state) => const NotesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.settings,
                name: 'settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    onboardingNotifier.dispose();
  });
  return router;
});
