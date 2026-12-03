import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_shell.dart';

class VolleyballScorecardApp extends StatelessWidget {
  const VolleyballScorecardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VolleyFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: AppShell(key: AppShell.navigationKey),
    );
  }
}
