import 'package:flutter/cupertino.dart';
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
    return CupertinoApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      color: Flutter95.primary,
      theme: CupertinoThemeData(
        primaryColor: appTheme?.primaryColor,
        textTheme: CupertinoTextThemeData(textStyle: appTheme?.textTheme),
      ),
      home: HomeInitializer(
        child: HomePage(),
      ),
    );
  }
}
