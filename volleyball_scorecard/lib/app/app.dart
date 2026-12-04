import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_shell.dart';
import '../widgets/keyboard_support.dart';

class VolleyballScorecardApp extends StatelessWidget {
  const VolleyballScorecardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VolleyFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      builder: (context, child) => KeyboardSupport(child: child!),
      home: AppShell(key: AppShell.navigationKey),
    );
  }
}
