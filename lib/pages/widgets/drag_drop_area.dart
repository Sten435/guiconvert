import 'dart:async';

import 'package:cross_file/cross_file.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/widgets.dart';

class DragDropArea extends StatelessWidget {
  const DragDropArea({
    required this.child,
    required this.onDrop,
    this.onDragEntered,
    this.onDragExited,
    super.key,
  });

  final Widget child;
  final FutureOr<void> Function(List<XFile> files)? onDrop;
  final void Function(DropEventDetails)? onDragEntered;
  final void Function(DropEventDetails)? onDragExited;

  @override
  Widget build(BuildContext context) {
    return DropTarget(
      onDragDone: (detail) async => onDrop?.call(detail.files),
      onDragEntered: (detail) => onDragEntered?.call(detail),
      onDragExited: (detail) => onDragExited?.call(detail),
      child: child,
    );
  }
}
