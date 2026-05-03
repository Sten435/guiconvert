import 'package:flutter/widgets.dart';
import 'package:flutter95/flutter95.dart';

class GroupBox95 extends StatelessWidget {
  const GroupBox95({
    super.key,
    required this.title,
    required this.child,
    this.padding = const EdgeInsets.all(12.0),
  });

  final String title;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: Container(
            width: double.infinity,
            padding: padding,
            decoration: BoxDecoration(
              color: Flutter95.background,
              border: Border(
                left: BorderSide(color: Flutter95.grays[3], width: 1.5),
                top: BorderSide(color: Flutter95.grays[3], width: 1.5),
                right: const BorderSide(color: Flutter95.white, width: 1.5),
                bottom: const BorderSide(color: Flutter95.white, width: 1.5),
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  left: const BorderSide(color: Flutter95.white, width: 1.0),
                  top: const BorderSide(color: Flutter95.white, width: 1.0),
                  right: BorderSide(color: Flutter95.grays[3], width: 1.0),
                  bottom: BorderSide(color: Flutter95.grays[3], width: 1.0),
                ),
              ),
              child: child,
            ),
          ),
        ),
        Positioned(
          left: 8.0,
          top: 0.0,
          child: Container(
            color: Flutter95.background,
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Text(
              title,
              style: Flutter95.textStyle.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
