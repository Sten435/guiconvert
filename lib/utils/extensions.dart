import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guiconvert/manager/drop_manager.dart';

extension DropManagerExtensions on BuildContext {
  DropManager get dropManager => read<DropManager>();
  DropManagerState get dropManagerState => dropManager.state;
}
