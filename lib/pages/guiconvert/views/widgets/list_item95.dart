import 'dart:io';

import 'package:flutter/material.dart' show Icon, Icons;
import 'package:flutter/widgets.dart';
import 'package:flutter95/flutter95.dart';
import 'package:guiconvert/pages/guiconvert/models/file_item.dart';

class ListItem95 extends StatelessWidget {
  const ListItem95({
    super.key,
    required this.item,
    required this.isSelected,
    required this.onTap,
    required this.onRename,
    required this.onRemove,
    this.enabled = true,
  });

  final FileItem item;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onRemove;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final foreground = isSelected ? Flutter95.white : Flutter95.black;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        color: isSelected ? Flutter95.primary : Flutter95.white,
        padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 5.0),
        child: Row(
          children: [
            _Preview(item: item),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.fileName,
                    style: Flutter95.textStyle.copyWith(
                      color: foreground,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.exportName}.${item.extension}',
                    style: Flutter95.textStyle.copyWith(
                      color: foreground,
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 54,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _SmallToolButton95(
                    tooltip: 'Rename',
                    icon: Icons.edit,
                    onTap: enabled ? onRename : null,
                  ),
                  const SizedBox(width: 6),
                  _SmallToolButton95(
                    tooltip: 'Remove',
                    icon: Icons.close,
                    onTap: enabled ? onRemove : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.item});

  final FileItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Flutter95.white,
        border: Border.all(color: Flutter95.black, width: 1.0),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.file(
            File(item.path),
            fit: BoxFit.cover,
            filterQuality: FilterQuality.low,
            errorBuilder: (context, error, stackTrace) {
              return Icon(
                _iconForStatus(item.status),
                size: 18,
                color: _iconColorForStatus(item.status),
              );
            },
          ),
          if (item.status != FileItemStatus.queued)
            Align(
              alignment: Alignment.bottomRight,
              child: Container(
                width: 14,
                height: 14,
                color: Flutter95.white,
                child: Icon(
                  _iconForStatus(item.status),
                  size: 12,
                  color: _iconColorForStatus(item.status),
                ),
              ),
            ),
        ],
      ),
    );
  }

  IconData _iconForStatus(FileItemStatus status) {
    return switch (status) {
      FileItemStatus.queued => Icons.image,
      FileItemStatus.converting => Icons.hourglass_empty,
      FileItemStatus.converted => Icons.check,
      FileItemStatus.failed => Icons.error_outline,
    };
  }

  Color _iconColorForStatus(FileItemStatus status) {
    return switch (status) {
      FileItemStatus.queued => Flutter95.black,
      FileItemStatus.converting => Flutter95.primary,
      FileItemStatus.converted => Flutter95.primary,
      FileItemStatus.failed => const Color(0xFF800000),
    };
  }
}

class _SmallToolButton95 extends StatelessWidget {
  const _SmallToolButton95({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 24,
      child: Tooltip95(
        message: tooltip,
        child: Button95(
          onTap: onTap,
          height: 24,
          padding: EdgeInsets.zero,
          child: Center(
            child: Icon(
              icon,
              size: 14,
              color: onTap == null ? Flutter95.grays[2] : Flutter95.black,
            ),
          ),
        ),
      ),
    );
  }
}
