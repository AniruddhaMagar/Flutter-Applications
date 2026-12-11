import 'package:daysflow/presentation/navigation/main_shell_screen.dart';
import 'package:daysflow/presentation/screens/home/home_screen.dart';
import 'package:daysflow/presentation/screens/monitoring/completion_calendar_screen.dart';
import 'package:daysflow/presentation/screens/monitoring/monitoring_screen.dart';
import 'package:daysflow/presentation/screens/onboarding/onboarding_screen.dart';
import 'package:daysflow/presentation/screens/onboarding/splash_screen.dart';
import 'package:daysflow/presentation/screens/profile/app_lock_screen.dart';
import 'package:daysflow/presentation/screens/profile/profile_screen.dart';
import 'package:daysflow/presentation/screens/profile/profile_sub_screens.dart';
import 'package:daysflow/presentation/screens/reports/reports_screen.dart';
import 'package:daysflow/presentation/screens/schedule/create_edit_schedule_screen.dart';
import 'package:daysflow/presentation/screens/schedule/schedule_details_screen.dart';
import 'package:daysflow/presentation/screens/schedule/schedule_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/lock',
        builder: (_, _) => const AppLockScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/schedule',
                builder: (_, _) => const ScheduleScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/monitoring',
                builder: (_, _) => const MonitoringScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/reports',
                builder: (_, _) => const ReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/schedule/create',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const CreateEditScheduleScreen(),
      ),
      GoRoute(
        path: '/schedule/edit/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => CreateEditScheduleScreen(
          scheduleId: state.pathParameters['id'],
        ),
      ),
      GoRoute(
        path: '/schedule/details/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => ScheduleDetailsScreen(
          scheduleId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/monitoring/calendar',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const CompletionCalendarScreen(),
      ),
      GoRoute(
        path: '/profile/edit',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/profile/notifications',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const NotificationSettingsScreen(),
      ),
      GoRoute(
        path: '/profile/appearance',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const AppearanceScreen(),
      ),
      GoRoute(
        path: '/profile/planning',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const PlanningPreferencesScreen(),
      ),
      GoRoute(
        path: '/profile/data',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const DataManagementScreen(),
      ),
      GoRoute(
        path: '/profile/security',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const AppLockSettingsScreen(),
      ),
      GoRoute(
        path: '/profile/about',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const AboutScreen(),
      ),
      GoRoute(
        path: '/profile/legal/:docType',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => LegalViewerScreen(
          docType: state.pathParameters['docType'] ?? 'privacy',
        ),
      ),
    ],
  );
});
