import 'package:flutter/material.dart';

import 'pages/app_shell_page.dart';
import 'services/app_state.dart';
import 'ui/app_theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AppStateScope(
      state: AppState(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'FishTrack',
        theme: buildAppTheme(),
        home: const AppShellPage(),
      ),
    );
  }
}
