import 'package:go_router/go_router.dart';

import '../calls/call_settings_screen.dart';
import '../features/activities/entry_form_screen.dart';
import '../features/activities/log_screen.dart';
import '../features/calendar/calendar_screen.dart';
import '../features/clients/client_form_screen.dart';
import '../features/clients/clients_screen.dart';
import '../features/company/company_screen.dart';
import '../features/home/home_screen.dart';
import '../features/projects/client_screen.dart';
import '../features/projects/project_form_screen.dart';

/// 화면 흐름: 홈 → 고객사 목록 → 고객사(프로젝트 목록) → 활동기록.
GoRouter buildRouter() => GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (c, s) => const HomeScreen()),
    GoRoute(path: '/calendar', builder: (c, s) => const CalendarScreen()),
    GoRoute(path: '/company', builder: (c, s) => const CompanyScreen()),
    GoRoute(path: '/calls', builder: (c, s) => const CallSettingsScreen()),
    GoRoute(
      path: '/clients',
      builder: (c, s) => const ClientsScreen(),
      routes: [
        GoRoute(path: 'new', builder: (c, s) => const ClientFormScreen()),
        GoRoute(
          path: ':cid',
          builder: (c, s) => ClientScreen(clientId: s.pathParameters['cid']!),
          routes: [
            GoRoute(
              path: 'edit',
              builder: (c, s) =>
                  ClientFormScreen(clientId: s.pathParameters['cid']),
            ),
            GoRoute(
              path: 'projects/new',
              builder: (c, s) =>
                  ProjectFormScreen(clientId: s.pathParameters['cid']!),
            ),
            GoRoute(
              path: 'projects/:pid',
              builder: (c, s) => LogScreen(
                clientId: s.pathParameters['cid']!,
                projectId: s.pathParameters['pid']!,
              ),
              routes: [
                GoRoute(
                  path: 'edit',
                  builder: (c, s) => ProjectFormScreen(
                    clientId: s.pathParameters['cid']!,
                    projectId: s.pathParameters['pid'],
                  ),
                ),
                GoRoute(
                  path: 'entries/new',
                  builder: (c, s) => EntryFormScreen(
                    clientId: s.pathParameters['cid']!,
                    projectId: s.pathParameters['pid']!,
                  ),
                ),
                GoRoute(
                  path: 'entries/:eid',
                  builder: (c, s) => EntryFormScreen(
                    clientId: s.pathParameters['cid']!,
                    projectId: s.pathParameters['pid']!,
                    activityId: s.pathParameters['eid'],
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
);
