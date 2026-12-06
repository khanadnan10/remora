import 'package:flutter/material.dart';

import 'router.dart';
import 'theme/app_theme.dart';

class RemoraApp extends StatelessWidget {
  const RemoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Remora',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      routerConfig: createAppRouter(),
    );
  }
}
