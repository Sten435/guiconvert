import 'package:flutter/widgets.dart';

class HomeInitializer extends StatefulWidget {
  const HomeInitializer({required this.child, super.key});

  final Widget child;

  @override
  State<HomeInitializer> createState() => _HomeInitializerState();
}

class _HomeInitializerState extends State<HomeInitializer> {
  @override
  Widget build(BuildContext context) => widget.child;
}
