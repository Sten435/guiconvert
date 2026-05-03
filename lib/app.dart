import 'package:flutter/material.dart';
import 'package:guiconvert/app/app_manager_provider.dart';
import 'package:guiconvert/app/app_router.dart';
import 'package:guiconvert/app/app_theme.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  @override
  Widget build(BuildContext context) {
    return AppTheme(
      child: AppManagerProvider(
        child: AppRouter(),
      ),
    );
  }
}
