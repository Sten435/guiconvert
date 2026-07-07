import 'package:flutter/material.dart';
import 'package:flutter95/flutter95.dart';
import 'package:guiconvert/app/app_theme.dart';
import 'package:guiconvert/pages/home/initializer/home_initializer.dart';
import 'package:guiconvert/pages/home/page/home_page.dart';

class AppRouter extends StatefulWidget {
  const AppRouter({super.key});

  @override
  State<AppRouter> createState() => _AppRouterState();

  /// A global key to access the navigator
  GlobalKey<NavigatorState> get navigatorKey => _AppRouterState._navigatorKey;
}

class _AppRouterState extends State<AppRouter> {
  /// A global key to access the navigator from anywhere in the app, for example to show dialogs or navigate without a BuildContext.
  static final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    final appTheme = AppTheme.maybeOf(context);
    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      color: Flutter95.primary,
      theme: ThemeData(
        useMaterial3: false,
        scaffoldBackgroundColor: Flutter95.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: appTheme?.primaryColor ?? Flutter95.primary,
        ),
        textTheme: ThemeData.light().textTheme.apply(
          fontFamily: appTheme?.textTheme.fontFamily,
          bodyColor: appTheme?.textTheme.color,
          displayColor: appTheme?.textTheme.color,
        ),
      ),
      builder: (context, child) {
        return DefaultTextStyle(
          style: appTheme?.textTheme ?? Flutter95.textStyle,
          child: IconTheme(
            data: const IconThemeData(color: Flutter95.black),
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
      home: HomeInitializer(
        child: HomePage(),
      ),
    );
  }
}
