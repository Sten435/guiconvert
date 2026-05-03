import 'package:flutter/widgets.dart';
import 'package:flutter95/flutter95.dart';
import 'package:flutter/material.dart' show Icons;

class WindowHeader95Extended extends StatelessWidget {
  const WindowHeader95Extended({
    super.key,
    required this.title,
    this.onClosePressed,
  });

  final String title;
  final VoidCallback? onClosePressed;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.only(top: 2.0, left: 2.0, right: 2.0),
        child: Container(
          height: 33,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Flutter95.headerDark,
                Flutter95.headerLight,
              ],
            ),
          ),
          child: Row(
            children: [
              const SizedBox(width: 8),
              if (title.isNotEmpty)
                Text(
                  title,
                  style: Flutter95.headerTextStyle,
                ),
              const Spacer(),
              // Minimize
              Button95(
                height: 24,
                padding: EdgeInsets.zero,
                onTap: null,
                child: const Padding(
                  padding: EdgeInsets.only(bottom: 6),
                  child: Icon(
                    Icons.minimize,
                    size: 18,
                    color: Flutter95.black,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              // Close
              Button95(
                height: 24,
                padding: EdgeInsets.zero,
                onTap: onClosePressed ?? () => Navigator.of(context).pop(),
                child: const Icon(
                  Icons.close,
                  size: 18,
                  color: Flutter95.black,
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}
