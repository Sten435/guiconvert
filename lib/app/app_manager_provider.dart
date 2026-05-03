import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guiconvert/manager/drop_manager.dart';

class AppManagerProvider extends StatelessWidget {
  const AppManagerProvider({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<DropManager>(
      create: (context) => DropManager(),
      child: child,
    );
  }
}
