import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'calls/call_log_host.dart';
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
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  /// 허용되지 않은 계정으로 로그인했을 때 그 이메일. 로그아웃된 뒤에도 안내 문구에 쓴다.
  String? _deniedEmail;
  bool _signingOut = false;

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
        gate = LoginScreen(denied: _deniedEmail);
      } else if (access.value != true) {
        _deniedEmail = user.email ?? '';
        if (!_signingOut) {
          _signingOut = true;
          FirebaseAuth.instance.signOut().whenComplete(
            () => _signingOut = false,
          );
        }
        gate = LoginScreen(denied: _deniedEmail);
      } else {
        _deniedEmail = null;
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
      scaffoldMessengerKey: _messenger,
      builder: (context, child) =>
          CallLogHost(messengerKey: _messenger, child: child!),
      locale: locale,
      supportedLocales: const [locale],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }
}
