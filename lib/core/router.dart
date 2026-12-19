import 'package:go_router/go_router.dart';

import '../features/activities/activity_screen.dart';
import '../features/clients/clients_screen.dart';
import '../features/intro/intro_screen.dart';
import '../features/projects/projects_screen.dart';

/// 화면 흐름: 인트로 → 고객사 목록 → 프로젝트 목록 → 활동기록
final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const IntroScreen()),
    GoRoute(
      path: '/clients',
      builder: (context, state) => const ClientsScreen(),
      routes: [
        GoRoute(
          path: ':clientId/projects',
          builder: (context, state) =>
              ProjectsScreen(clientId: state.pathParameters['clientId']!),
          routes: [
            GoRoute(
              path: ':projectId/activities',
              builder: (context, state) => ActivityScreen(
                clientId: state.pathParameters['clientId']!,
                projectId: state.pathParameters['projectId']!,
              ),
            ),
          ],
        ),
      ],
    ),
  ],
);
