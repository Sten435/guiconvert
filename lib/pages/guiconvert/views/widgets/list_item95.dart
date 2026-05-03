import 'package:flutter/widgets.dart';
import 'package:flutter95/flutter95.dart';
import 'package:guiconvert/pages/guiconvert/models/file_item.dart';

class ListItem95 extends StatelessWidget {
  const ListItem95({
    super.key,
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  final FileItem item;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        color: isSelected ? Flutter95.primary : Flutter95.white,
        padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Flutter95.white,
                border: Border.all(color: Flutter95.black, width: 1.0), 
              ),
              child: item.icon,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                item.fileName,
                style: Flutter95.textStyle.copyWith(
                  color: isSelected ? Flutter95.white : Flutter95.black,
                  fontSize: 14,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
