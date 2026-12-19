import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/firebase_status.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'data/providers.dart';
import 'features/auth/login_screen.dart';

class GogangApp extends ConsumerStatefulWidget {
  const GogangApp({super.key});

  @override
  ConsumerState<GogangApp> createState() => _GogangAppState();
}

class _GogangAppState extends ConsumerState<GogangApp> {
  final GoRouter _router = buildRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final firebase = ref.watch(firebaseReadyProvider);
    final auth = ref.watch(authUserProvider);
    final user = auth.value;
    final access = ref.watch(accessAllowedProvider);

    Widget? gate;
    if (firebase) {
      if (auth.isLoading || (user != null && access.isLoading)) {
        gate = const Scaffold(backgroundColor: C.bg);
      } else if (user == null) {
        gate = const LoginScreen();
      } else if (access.value != true) {
        final email = user.email;
        FirebaseAuth.instance.signOut();
        gate = LoginScreen(denied: email);
      }
    }

    const locale = Locale('ko', 'KR');
    if (gate != null) {
      return MaterialApp(
        title: '고갱님',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: locale,
        supportedLocales: const [locale],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: gate,
      );
    }
    return MaterialApp.router(
      title: '고갱님',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      routerConfig: _router,
      locale: locale,
      supportedLocales: const [locale],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }
}
