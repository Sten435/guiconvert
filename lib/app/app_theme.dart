import 'package:flutter/widgets.dart';
import 'package:flutter95/flutter95.dart';

class AppTheme extends StatefulWidget {
  const AppTheme({super.key, required this.child});

  final Widget child;

  @override
  State<AppTheme> createState() => _AppThemeState();

  static AppThemeScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppThemeScope>();
  }

  static AppThemeScope? maybeRead(BuildContext context) {
    return context.getInheritedWidgetOfExactType<AppThemeScope>();
  }
}

class _AppThemeState extends State<AppTheme> {
  // default text style for the app, based on the classic Windows 95 font stack, with fallbacks to safe desktop fonts. This ensures that the app looks consistent across different platforms and devices, while still maintaining the nostalgic Windows 95 aesthetic.
  final windows95TextStyle = Flutter95.textStyle.copyWith(
    // Use classic Win95 faces first, then safe desktop fallbacks.
    fontFamily: 'MS Sans Serif',
    fontFamilyFallback: const ['Tahoma', 'Geneva', 'Arial'],
  );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      maintainBottomViewPadding: false,
      minimum: EdgeInsets.zero,
      child: Elevation95(
        child: AppThemeScope(
          textTheme: windows95TextStyle,
          primaryColor: Flutter95.primary,
          child: widget.child,
        ),
      ),
    );
  }
}

class AppThemeScope extends InheritedWidget {
  const AppThemeScope({
    super.key,
    required super.child,
    required this.textTheme,
    required this.primaryColor,
  });

  final TextStyle textTheme;
  final Color primaryColor;

  @override
  bool updateShouldNotify(covariant AppThemeScope oldWidget) {
    return textTheme != oldWidget.textTheme;
  }
}
