import 'package:flutter/widgets.dart';
import 'package:flutter95/flutter95.dart';

class BlueButton95 extends StatefulWidget {
  const BlueButton95({
    super.key,
    this.onTap,
    this.child,
    this.padding = const EdgeInsets.symmetric(vertical: 8, horizontal: 20),
    this.height = 36,
  });

  final Function()? onTap;
  final Widget? child;
  final EdgeInsetsGeometry padding;
  final double height;

  @override
  State<BlueButton95> createState() => _BlueButton95State();
}

class _BlueButton95State extends State<BlueButton95> {
  static const _buttonTextSize = 13.0;

  bool _tapped = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;

    return SizedBox(
      height: widget.height,
      child: GestureDetector(
        onTap: widget.onTap,
        onTapDown: (details) => setState(() {
          if (widget.onTap != null) _tapped = true;
        }),
        onTapUp: (details) => setState(() => _tapped = false),
        onTapCancel: () => setState(() => _tapped = false),
        child: Container(
          decoration: _tapped ? Flutter95.pressedDecorationOutside : Flutter95.elevatedDecorationOutside,
          child: Container(
            padding: widget.padding,
            decoration: enabled
                ? BoxDecoration(
                    color: Flutter95.primary,
                    border: Border(
                      top: BorderSide(
                        color: _tapped ? Flutter95.grays[2] : Flutter95.grays[0],
                        width: 1.5,
                      ),
                      left: BorderSide(
                        color: _tapped ? Flutter95.grays[2] : Flutter95.grays[0],
                        width: 1.5,
                      ),
                      bottom: BorderSide(
                        color: _tapped ? Flutter95.grays[0] : Flutter95.grays[2],
                        width: 1.5,
                      ),
                      right: BorderSide(
                        color: _tapped ? Flutter95.grays[0] : Flutter95.grays[2],
                        width: 1.5,
                      ),
                    ),
                  )
                : Flutter95.elevatedDecoration,
            child: DefaultTextStyle(
              style: enabled
                  ? Flutter95.textStyle.copyWith(color: Flutter95.white, fontSize: _buttonTextSize)
                  : Flutter95.disabledTextStyle.copyWith(fontSize: _buttonTextSize),
              child: Padding(
                padding: _tapped ? const EdgeInsets.only(top: 1.0, left: 1.0) : const EdgeInsets.all(0.0),
                child: Center(child: widget.child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
