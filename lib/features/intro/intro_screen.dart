import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants.dart';
import '../../core/firebase_status.dart';

class IntroScreen extends ConsumerWidget {
  const IntroScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firebaseReady = ref.watch(firebaseReadyProvider);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppConstants.appName,
              style: Theme.of(context).textTheme.displayMedium,
            ),
            const SizedBox(height: 8),
            const Text('고객 활동기록'),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: () => context.go('/clients'),
              child: const Text('시작하기'),
            ),
            if (!firebaseReady) ...[
              const SizedBox(height: 16),
              const Text('Firebase 미설정 상태입니다'),
            ],
          ],
        ),
      ),
    );
  }
}
