import 'package:material_ui/material_ui.dart';

import 'core/router.dart';
import 'core/theme.dart';

class GogangApp extends StatelessWidget {
  const GogangApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '고갱',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      routerConfig: appRouter,
      locale: const Locale('ko', 'KR'),
      supportedLocales: const [Locale('ko', 'KR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }
}
