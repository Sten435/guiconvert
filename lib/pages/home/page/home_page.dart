import 'package:flutter/widgets.dart';
import 'package:guiconvert/pages/guiconvert/views/main_view.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  Widget build(BuildContext context) {
    return const MainView();
  }
}
