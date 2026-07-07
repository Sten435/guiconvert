import 'package:flutter/material.dart';
import 'package:flutter95/flutter95.dart';
import 'package:guiconvert/pages/guiconvert/models/file_item.dart';
import 'package:guiconvert/pages/guiconvert/viewmodels/main_viewmodel.dart';
import 'package:guiconvert/pages/guiconvert/views/widgets/blue_button95.dart';
import 'package:guiconvert/pages/guiconvert/views/widgets/group_box95.dart';
import 'package:guiconvert/pages/guiconvert/views/widgets/list_item95.dart';
import 'package:guiconvert/pages/widgets/drag_drop_area.dart';
import 'package:iconvert/iconvert.dart';
import 'package:provider/provider.dart';

class MainView extends StatefulWidget {
  const MainView({super.key});

  @override
  State<MainView> createState() => _MainViewState();
}

class _MainViewState extends State<MainView> {
  late final MainViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = MainViewModel();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: const MainViewContent(),
    );
  }
}

class MainViewContent extends StatefulWidget {
  const MainViewContent({super.key});

  @override
  State<MainViewContent> createState() => _MainViewContentState();
}

class _MainViewContentState extends State<MainViewContent> {
  bool _isDraggingFile = false;

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MainViewModel>();

    return DragDropArea(
      onDrop: (dropped) async {
        setState(() => _isDraggingFile = false);
        await context.read<MainViewModel>().addDroppedFiles(dropped);
      },
      onDragEntered: (details) {
        setState(() => _isDraggingFile = true);
      },
      onDragExited: (details) {
        setState(() => _isDraggingFile = false);
      },
      child: SizedBox.expand(
        child: ColoredBox(
          color: Flutter95.background,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
            child: Column(
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: GroupBox95(
                                title: 'Files',
                                padding: const EdgeInsets.all(4.0),
                                child: _buildFilesPanel(viewModel),
                              ),
                            ),
                            const SizedBox(height: 8),
                            _buildFileButtons(viewModel),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildTopSettingsGroups(viewModel),
                            const SizedBox(height: 8),
                            _buildExportGroup(viewModel),
                            const Spacer(),
                            const SizedBox(height: 8),
                            _buildActionButtons(viewModel),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                _buildStatusBar(viewModel),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilesPanel(MainViewModel viewModel) {
    return Container(
      color: Flutter95.white,
      width: double.infinity,
      child: Stack(
        children: [
          if (viewModel.files.isEmpty)
            Center(
              child: Text(
                _isDraggingFile ? 'Drop image files here' : 'Add or drag image files here',
                style: Flutter95.textStyle,
              ),
            )
          else
            ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: viewModel.files.length,
              itemBuilder: (context, index) {
                final file = viewModel.files[index];
                return ListItem95(
                  item: file,
                  isSelected: viewModel.selectedFile?.path == file.path,
                  enabled: !viewModel.isConverting,
                  onTap: () => viewModel.selectFile(file),
                  onRename: () => _showRenameDialog(context, viewModel, file),
                  onRemove: () => _showRemoveDialog(context, viewModel, file),
                );
              },
            ),
          if (_isDraggingFile)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  alignment: Alignment.center,
                  color: Flutter95.primary.withValues(alpha: 0.14),
                  child: Container(
                    decoration: Flutter95.pressedDecorationOutside.copyWith(
                      color: Flutter95.background,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Text(
                      'DROP FILES',
                      style: Flutter95.textStyle.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFileButtons(MainViewModel viewModel) {
    return Row(
      children: [
        Expanded(
          child: _fixedButton95(
            label: 'ADD FILES...',
            onTap: viewModel.isConverting ? null : () => viewModel.pickFiles(),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _fixedButton95(
            label: 'CLEAR ALL',
            onTap: viewModel.hasFiles && !viewModel.isConverting ? viewModel.clearAll : null,
          ),
        ),
      ],
    );
  }

  Widget _buildTopSettingsGroups(MainViewModel viewModel) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 500) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildOutputFormatGroup(viewModel, columns: 2),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildFilenameGroup(viewModel),
              ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildOutputFormatGroup(
              viewModel,
              columns: constraints.maxWidth >= 430 ? 4 : 3,
            ),
            const SizedBox(height: 8),
            _buildFilenameGroup(viewModel),
          ],
        );
      },
    );
  }

  Widget _buildOutputFormatGroup(MainViewModel viewModel, {int columns = 3}) {
    return GroupBox95(
      title: 'Output Format',
      padding: const EdgeInsets.all(7.0),
      child: Padding(
        padding: const EdgeInsets.all(3.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _formatRows(viewModel, columns: columns),
        ),
      ),
    );
  }

  Widget _buildFilenameGroup(MainViewModel viewModel) {
    return GroupBox95(
      title: 'Filename',
      padding: const EdgeInsets.all(7.0),
      child: Padding(
        padding: const EdgeInsets.all(3.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _checkboxLine95(
              value: viewModel.preserveOriginal,
              onChanged: viewModel.isConverting ? null : viewModel.togglePreserveOriginal,
              label: 'Use entered export names',
            ),
            const SizedBox(height: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _fixedButton95(
                  label: 'BATCH RENAME...',
                  onTap: viewModel.hasFiles && !viewModel.isConverting ? () => _showBatchRenameDialog(context, viewModel) : null,
                ),
                const SizedBox(height: 6),
                _fixedButton95(
                  label: 'RESET NAMES',
                  onTap: viewModel.hasFiles && !viewModel.isConverting ? viewModel.resetNamesToOriginal : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExportGroup(MainViewModel viewModel) {
    return GroupBox95(
      title: 'Export',
      padding: const EdgeInsets.all(7.0),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _radioLine95(
                    value: viewModel.exportMode == ExportMode.folder,
                    onChanged: viewModel.isConverting ? null : () => viewModel.setExportMode(ExportMode.folder),
                    label: 'Folder',
                  ),
                ),
                Expanded(
                  child: _radioLine95(
                    value: viewModel.exportMode == ExportMode.originalFolders,
                    onChanged: viewModel.isConverting ? null : () => viewModel.setExportMode(ExportMode.originalFolders),
                    label: 'Original',
                  ),
                ),
                Expanded(
                  child: _radioLine95(
                    value: viewModel.exportMode == ExportMode.zip,
                    onChanged: viewModel.isConverting ? null : () => viewModel.setExportMode(ExportMode.zip),
                    label: 'ZIP',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _targetLabel(viewModel),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                _fixedButton95(
                  label: viewModel.exportMode == ExportMode.zip ? 'SAVE AS...' : 'BROWSE...',
                  width: 104,
                  height: 28,
                  onTap: viewModel.isConverting
                      ? null
                      : viewModel.exportMode == ExportMode.originalFolders
                      ? null
                      : viewModel.exportMode == ExportMode.zip
                      ? () => viewModel.browseZipDestination()
                      : () => viewModel.browseDestination(),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Container(
              width: double.infinity,
              height: 28,
              decoration: Flutter95.pressedDecorationOutside.copyWith(color: Flutter95.white),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.centerLeft,
              child: Text(
                _targetText(viewModel),
                style: Flutter95.textStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(MainViewModel viewModel) {
    return Row(
      children: [
        Expanded(
          child: _fixedButton95(
            label: 'RESET',
            onTap: viewModel.isConverting ? null : viewModel.reset,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: BlueButton95(
            onTap: viewModel.canConvert ? () => viewModel.convert() : null,
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(viewModel.isConverting ? 'CONVERTING' : 'CONVERT'),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _formatRows(MainViewModel viewModel, {required int columns}) {
    final rows = <Widget>[];
    final formats = viewModel.outputFormats;

    for (var index = 0; index < formats.length; index += columns) {
      final rowFormats = formats.skip(index).take(columns).toList(growable: false);
      rows.add(
        Row(
          children: [
            for (final format in rowFormats)
              Expanded(
                child: _checkboxLine95(
                  value: viewModel.isFormatSelected(format),
                  onChanged: viewModel.isConverting ? null : (value) => viewModel.toggleFormat(format, value),
                  label: _formatLabel(format),
                ),
              ),
            for (var spacer = rowFormats.length; spacer < columns; spacer++) const Expanded(child: SizedBox.shrink()),
          ],
        ),
      );

      if (index + columns < formats.length) {
        rows.add(const SizedBox(height: 10));
      }
    }

    return rows;
  }

  Widget _buildStatusBar(MainViewModel viewModel) {
    final statusText = _isDraggingFile ? 'Drop image files to add them' : viewModel.statusMessage;
    final countText = viewModel.isConverting ? 'Working' : '${viewModel.files.length} file${viewModel.files.length == 1 ? '' : 's'}';

    return Container(
      decoration: Flutter95.pressedDecorationOutside,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 4,
              child: _statusCell(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        statusText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (viewModel.hasDetails) ...[
                      const SizedBox(width: 4),
                      _fixedButton95(
                        label: 'DETAILS',
                        width: 64,
                        height: 22,
                        fontSize: 11,
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        onTap: () => _showDetailsDialog(context, viewModel),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 2),
            Expanded(
              flex: 1,
              child: _statusCell(
                child: Text(
                  countText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusCell({required Widget child}) {
    return Container(
      decoration: Flutter95.pressedDecorationOutside.copyWith(
        border: Border(
          left: BorderSide(color: Flutter95.grays[0], width: 1.5),
          top: BorderSide(color: Flutter95.grays[0], width: 1.5),
          right: const BorderSide(color: Flutter95.white, width: 1.5),
          bottom: const BorderSide(color: Flutter95.white, width: 1.5),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      alignment: Alignment.centerLeft,
      child: child,
    );
  }

  Widget _fixedButton95({
    required String label,
    required VoidCallback? onTap,
    double? width,
    double height = 30,
    double fontSize = 13,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
  }) {
    return SizedBox(
      width: width ?? double.infinity,
      child: Button95(
        onTap: onTap,
        height: height,
        padding: padding,
        child: DefaultTextStyle.merge(
          style: TextStyle(fontSize: fontSize),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }

  Widget _checkboxLine95({
    required bool value,
    required String label,
    required ValueChanged<bool?>? onChanged,
  }) {
    final enabled = onChanged != null;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? () => onChanged(!value) : null,
      child: Row(
        children: [
          IgnorePointer(
            child: Checkbox95(
              value: value,
              onChanged: enabled ? (_) {} : null,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: Flutter95.textStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _radioLine95({
    required bool value,
    required String label,
    required VoidCallback? onChanged,
  }) {
    final enabled = onChanged != null;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onChanged : null,
      child: Row(
        children: [
          _RadioMark95(
            value: value,
            enabled: enabled,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: enabled ? Flutter95.textStyle : Flutter95.disabledTextStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showRenameDialog(
    BuildContext context,
    MainViewModel viewModel,
    FileItem file,
  ) async {
    var submitted = false;
    await showDialog<void>(
      context: context,
      requestFocus: true,
      builder: (dialogContext) {
        return _FocusedDialogTextField95(
          initialText: file.exportName,
          debugLabel: 'rename-file-dialog',
          builder: (context, controller, focusNode) {
            void submitRename() {
              if (submitted) return;

              final navigator = Navigator.of(dialogContext);
              final exportName = controller.text;

              submitted = true;
              focusNode.unfocus();
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!navigator.mounted) return;

                if (!viewModel.renameFile(file, exportName)) {
                  submitted = false;
                  return;
                }

                navigator.pop();
              });
            }

            return _DialogShell95(
              title: 'Rename',
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    file.fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  TextField95(
                    controller: controller,
                    focusNode: focusNode,
                    autofocus: true,
                    onSubmitted: (_) => submitRename(),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _dialogButton(
                        label: 'OK',
                        onTap: submitRename,
                      ),
                      const SizedBox(width: 8),
                      _dialogButton(
                        label: 'CANCEL',
                        onTap: () => Navigator.of(dialogContext).pop(),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showBatchRenameDialog(
    BuildContext context,
    MainViewModel viewModel,
  ) async {
    var submitted = false;
    await showDialog<void>(
      context: context,
      requestFocus: true,
      builder: (dialogContext) {
        return _FocusedDialogTextField95(
          initialText: 'image',
          debugLabel: 'batch-rename-dialog',
          builder: (context, controller, focusNode) {
            void submitBatchRename() {
              if (submitted) return;

              final navigator = Navigator.of(dialogContext);
              final baseName = controller.text;

              submitted = true;
              focusNode.unfocus();
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!navigator.mounted) return;

                if (!viewModel.batchRename(baseName)) {
                  submitted = false;
                  return;
                }

                navigator.pop();
              });
            }

            return _DialogShell95(
              title: 'Batch Rename',
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Base export name:'),
                  const SizedBox(height: 8),
                  TextField95(
                    controller: controller,
                    focusNode: focusNode,
                    autofocus: true,
                    onSubmitted: (_) => submitBatchRename(),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _dialogButton(
                        label: 'OK',
                        onTap: submitBatchRename,
                      ),
                      const SizedBox(width: 8),
                      _dialogButton(
                        label: 'CANCEL',
                        onTap: () => Navigator.of(dialogContext).pop(),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showDetailsDialog(
    BuildContext context,
    MainViewModel viewModel,
  ) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return _DialogShell95(
          title: 'Details',
          width: 620,
          child: SizedBox(
            height: 320,
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: Flutter95.pressedDecorationOutside.copyWith(
                      color: Flutter95.white,
                    ),
                    padding: const EdgeInsets.all(6),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        viewModel.detailsText,
                        style: Flutter95.textStyle,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: _dialogButton(
                    label: 'OK',
                    onTap: () => Navigator.of(dialogContext).pop(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showRemoveDialog(
    BuildContext context,
    MainViewModel viewModel,
    FileItem file,
  ) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return _DialogShell95(
          title: 'Remove Image',
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Remove this image from the import list?'),
              const SizedBox(height: 8),
              Container(
                decoration: Flutter95.pressedDecorationOutside.copyWith(
                  color: Flutter95.white,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  file.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _dialogButton(
                    label: 'REMOVE',
                    onTap: () {
                      viewModel.removeFile(file);
                      Navigator.of(dialogContext).pop();
                    },
                  ),
                  const SizedBox(width: 8),
                  _dialogButton(
                    label: 'CANCEL',
                    onTap: () => Navigator.of(dialogContext).pop(),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _dialogButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return _fixedButton95(label: label, onTap: onTap, width: 86, height: 30);
  }

  String _formatLabel(ImageFormat format) => format.extension.toUpperCase();

  String _targetLabel(MainViewModel viewModel) {
    return switch (viewModel.exportMode) {
      ExportMode.folder => 'Folder:',
      ExportMode.originalFolders => 'Original folders:',
      ExportMode.zip => 'ZIP file:',
    };
  }

  String _targetText(MainViewModel viewModel) {
    return switch (viewModel.exportMode) {
      ExportMode.folder => viewModel.destination.isEmpty ? 'No folder selected' : viewModel.destination,
      ExportMode.originalFolders => 'Each file exports beside its source',
      ExportMode.zip => viewModel.zipPath.isEmpty ? 'No ZIP selected' : viewModel.zipPath,
    };
  }
}

class _RadioMark95 extends StatelessWidget {
  const _RadioMark95({
    required this.value,
    required this.enabled,
  });

  final bool value;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _RadioMark95Painter(
        value: value,
        enabled: enabled,
      ),
      size: const Size.square(16),
    );
  }
}

class _RadioMark95Painter extends CustomPainter {
  const _RadioMark95Painter({
    required this.value,
    required this.enabled,
  });

  final bool value;
  final bool enabled;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(
      ((size.width - 16) / 2).floorToDouble(),
      ((size.height - 16) / 2).floorToDouble(),
    );
    final fill = Paint()
      ..color = enabled ? Flutter95.white : Flutter95.background
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;
    final dark = Paint()
      ..color = Flutter95.grays[3]
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;
    final light = Paint()
      ..color = Flutter95.white
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;
    final middle = Paint()
      ..color = Flutter95.grays[2]
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;

    Rect pixelRect(double left, double top, double width, double height) {
      return Rect.fromLTWH(
        origin.dx + left,
        origin.dy + top,
        width,
        height,
      );
    }

    void drawBand(Paint paint, double left, double top, double width) {
      canvas.drawRect(pixelRect(left, top, width, 1), paint);
    }

    for (final band in const [
      [5.0, 1.0, 6.0],
      [3.0, 2.0, 10.0],
      [2.0, 3.0, 12.0],
      [1.0, 4.0, 14.0],
      [1.0, 5.0, 14.0],
      [1.0, 6.0, 14.0],
      [1.0, 7.0, 14.0],
      [1.0, 8.0, 14.0],
      [1.0, 9.0, 14.0],
      [1.0, 10.0, 14.0],
      [1.0, 11.0, 14.0],
      [2.0, 12.0, 12.0],
      [3.0, 13.0, 10.0],
      [5.0, 14.0, 6.0],
    ]) {
      drawBand(fill, band[0], band[1], band[2]);
    }

    drawBand(dark, 5, 1, 6);
    drawBand(dark, 3, 2, 2);
    drawBand(dark, 2, 3, 1);
    canvas.drawRect(pixelRect(1, 4, 1, 7), dark);

    drawBand(middle, 5, 2, 6);
    drawBand(middle, 3, 3, 2);
    canvas.drawRect(pixelRect(2, 4, 1, 7), middle);

    drawBand(light, 11, 2, 2);
    drawBand(light, 13, 3, 1);
    canvas.drawRect(pixelRect(14, 4, 1, 8), light);
    drawBand(light, 13, 12, 1);
    drawBand(light, 11, 13, 2);
    drawBand(light, 5, 14, 6);

    if (value) {
      final dot = Paint()
        ..color = enabled ? Flutter95.black : Flutter95.grays[3]
        ..style = PaintingStyle.fill
        ..isAntiAlias = false;

      drawBand(dot, 7, 6, 2);
      canvas.drawRect(pixelRect(6, 7, 4, 3), dot);
      drawBand(dot, 7, 10, 2);
    }
  }

  @override
  bool shouldRepaint(covariant _RadioMark95Painter oldDelegate) {
    return value != oldDelegate.value || enabled != oldDelegate.enabled;
  }
}

class _DialogShell95 extends StatelessWidget {
  const _DialogShell95({
    required this.title,
    required this.child,
    this.width = 420,
  });

  final String title;
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: width,
          maxHeight: MediaQuery.of(context).size.height * 0.86,
        ),
        child: IntrinsicHeight(
          child: Scaffold95(
            title: title,
            body: Padding(
              padding: const EdgeInsets.all(10),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _FocusedDialogTextField95 extends StatefulWidget {
  const _FocusedDialogTextField95({
    required this.initialText,
    required this.debugLabel,
    required this.builder,
  });

  final String initialText;
  final String debugLabel;
  final Widget Function(
    BuildContext context,
    TextEditingController controller,
    FocusNode focusNode,
  )
  builder;

  @override
  State<_FocusedDialogTextField95> createState() => _FocusedDialogTextField95State();
}

class _FocusedDialogTextField95State extends State<_FocusedDialogTextField95> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
    _focusNode = FocusNode(debugLabel: widget.debugLabel);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      FocusScope.of(context).requestFocus(_focusNode);
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _controller, _focusNode);
  }
}
