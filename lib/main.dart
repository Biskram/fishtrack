import 'package:flutter/material.dart';

import 'pages/app_shell_page.dart';
import 'pages/login_page.dart';
import 'services/app_state.dart';
import 'ui/app_style_mode.dart';
import 'ui/app_theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AppState _state;

  @override
  void initState() {
    super.initState();
    _state = AppState();
  }

  @override
  Widget build(BuildContext context) {
    return AppStateScope(
      state: _state,
      child: AnimatedBuilder(
        animation: _state,
        builder: (context, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'FishTrack',
          theme: buildAppTheme(styleMode: AppStyleMode.forecastNavy),
          home: !_state.ready
              ? const Scaffold(
                  body: SafeArea(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              : _state.isAuthenticated
                  ? const AppShellPage()
                  : const LoginPage(),
        ),
      ),
    );
  }
}
