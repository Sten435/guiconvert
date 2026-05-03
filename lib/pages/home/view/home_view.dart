import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';
import 'package:flutter95/flutter95.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guiconvert/manager/drop_manager.dart';
import 'package:guiconvert/pages/widgets/drag_drop_area.dart';
import 'package:guiconvert/utils/extensions.dart';
import 'package:guiconvert/utils/thumbnail_repository.dart';
import 'package:iconvert/iconvert.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  late final _dropManager = context.dropManager;
  final _thumbnailRepository = ThumbnailRepository(
    maxMemoryEntries: 350,
    maxConcurrentTasks: 3,
  );

  int imageWidth = 200;
  bool previewWindows95Effect = true;
  bool _isDraggingFile = false;

  @override
  void dispose() {
    _thumbnailRepository.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DragDropArea(
      onDrop: (dropped) {
        _dropManager.addFiles(dropped);
      },
      onDragEntered: (details) {
        setState(() => _isDraggingFile = true);
      },
      onDragExited: (details) {
        setState(() => _isDraggingFile = false);
      },
      child: BlocBuilder<DropManager, DropManagerState>(
        builder: (context, dropManagerState) {
          final files = dropManagerState.files.toList(growable: false);
          return Column(
            children: [
              SingleChildScrollView(
                padding: EdgeInsets.only(top: 12, bottom: 4),
                scrollDirection: Axis.vertical,
                child: SingleChildScrollView(
                  padding: EdgeInsets.zero,
                  scrollDirection: Axis.horizontal,
                  primary: false,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 16,
                    children: [
                      Button95(
                        onTap: () => setState(() => previewWindows95Effect = !previewWindows95Effect),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        child: Text(
                          previewWindows95Effect ? 'EFFECT: ON' : 'EFFECT: OFF',
                        ),
                      ),
                      Button95(
                        onTap: () async {
                          await _thumbnailRepository.clearCaches();
                          if (mounted) setState(() {});
                        },
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        child: const Text('CLEAR CACHE'),
                      ),
                      ...ImageFormat.values.map(
                        (format) => Elevation95(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                            child: Text(format.name.toUpperCase()),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Divider95(height: 8),
              Expanded(
                flex: 5,
                child: Elevation95(
                  type: !_isDraggingFile ? Elevation95Type.down : Elevation95Type.up,
                  child: Builder(
                    builder: (context) {
                      if (files.isEmpty) {
                        return Center(child: Text('Drag and drop image files here'));
                      }

                      return LayoutBuilder(
                        builder: (context, constraints) {
                          final crossAxisCount = math.max(1, (constraints.maxWidth / imageWidth).floor());
                          return GridView.builder(
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              mainAxisSpacing: 8,
                              crossAxisSpacing: 8,
                            ),
                            padding: EdgeInsets.zero,
                            itemCount: files.length,
                            cacheExtent: 280,
                            itemBuilder: (context, index) {
                              final file = files[index];
                              return ImageLoader(
                                file: file,
                                applyWindows95Effect: previewWindows95Effect,
                                thumbnailRepository: _thumbnailRepository,
                                tileSize: imageWidth,
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
              if (files.isNotEmpty)
                Material(
                  type: MaterialType.transparency,
                  child: Slider.adaptive(
                    value: imageWidth.toDouble(),
                    onChanged: (value) => setState(() => imageWidth = value.round()),
                    min: 50,
                    max: 400,
                    showValueIndicator: ShowValueIndicator.alwaysVisible,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class ImageLoader extends StatefulWidget {
  const ImageLoader({
    required this.file,
    required this.applyWindows95Effect,
    required this.thumbnailRepository,
    required this.tileSize,
    super.key,
  });

  final XFile file;
  final bool applyWindows95Effect;
  final ThumbnailRepository thumbnailRepository;
  final int tileSize;

  @override
  State<ImageLoader> createState() => _ImageLoaderState();
}

class _ImageLoaderState extends State<ImageLoader> with AutomaticKeepAliveClientMixin {
  late final file = widget.file;

  @override
  bool get wantKeepAlive => false;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder<Uint8List>(
      future: widget.thumbnailRepository.getThumbnail(
        filePath: file.path,
        targetWidth: widget.tileSize,
        targetHeight: widget.tileSize,
      ),
      builder: (context, asyncSnapshot) {
        if (asyncSnapshot.hasData) {
          final bytes = asyncSnapshot.data!;
          if (!widget.applyWindows95Effect) {
            return Image.memory(
              bytes,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.low,
              gaplessPlayback: true,
            );
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final targetWidth = constraints.maxWidth.isFinite ? constraints.maxWidth : 200;
              final targetHeight = constraints.maxHeight.isFinite ? constraints.maxHeight : 200;

              // Decode to a smaller raster and upscale with nearest filtering.
              final decodeWidth = math.max(1, (targetWidth / 2).round());
              final decodeHeight = math.max(1, (targetHeight / 2).round());
              final pixelatedProvider = ResizeImage.resizeIfNeeded(
                decodeWidth,
                decodeHeight,
                MemoryImage(bytes),
              );

              return Stack(
                fit: StackFit.expand,
                children: [
                  ColorFiltered(
                    colorFilter: const ColorFilter.matrix([
                      // Very light vintage shift; keeps most original image detail.
                      0.95, 0.03, 0.02, 0, 0,
                      0.02, 0.95, 0.03, 0, 0,
                      0.02, 0.04, 0.94, 0, 0,
                      0, 0, 0, 1, 0,
                    ]),
                    child: Image(
                      image: pixelatedProvider,
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.none,
                      gaplessPlayback: true,
                    ),
                  ),
                  IgnorePointer(
                    child: ColoredBox(
                      color: const Color(0x0DC3C7CB),
                    ),
                  ),
                  IgnorePointer(
                    child: CustomPaint(
                      painter: _Win95ScanlineOverlayPainter(),
                    ),
                  ),
                ],
              );
            },
          );
        } else if (asyncSnapshot.hasError) {
          return Container(
            color: Colors.red[300],
            child: Center(
              child: Text('Error loading ${file.path.split('/').last}'),
            ),
          );
        } else if ([ConnectionState.waiting, ConnectionState.active].contains(asyncSnapshot.connectionState)) {
          return Container(
            color: Colors.grey[300],
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        } else if (asyncSnapshot.connectionState == ConnectionState.active) {
          return Container(
            color: Colors.grey[300],
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        } else if (asyncSnapshot.connectionState == ConnectionState.done) {
          return Container(
            color: Colors.green[300],
            child: Center(
              child: Text(file.path.split('/').last),
            ),
          );
        }

        return Container(
          color: Colors.grey[300],
          child: Center(
            child: Text(file.path.split('/').last),
          ),
        );
      },
    );
  }
}

class _Win95ScanlineOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = const Color(0x08000000)
      ..strokeWidth = 1;

    for (var y = 0.0; y < size.height; y += 3) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
