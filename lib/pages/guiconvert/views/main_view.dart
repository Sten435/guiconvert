import 'package:flutter/material.dart';
import 'package:flutter95/flutter95.dart';
import 'package:provider/provider.dart';
import 'package:guiconvert/pages/guiconvert/models/file_item.dart';
import 'package:guiconvert/pages/guiconvert/viewmodels/main_viewmodel.dart';
import 'package:guiconvert/pages/guiconvert/views/widgets/group_box95.dart';
import 'package:guiconvert/pages/guiconvert/views/widgets/list_item95.dart';
import 'package:guiconvert/pages/guiconvert/views/widgets/blue_button95.dart';
import 'package:guiconvert/pages/guiconvert/views/widgets/window_header95_extended.dart';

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
    // Default mock data based on image
    _viewModel.setFiles([
      FileItem(fileName: "flower_photo.png", icon: Container(color: Colors.blue[200], child: const Icon(Icons.image, size: 16))),
      FileItem(fileName: "cat_picture.bmp", icon: Container(color: Colors.white, child: const Icon(Icons.monitor, size: 16))),
      FileItem(fileName: "landscape_image.jpeg", icon: Container(color: Colors.yellow[200], child: const Icon(Icons.person, size: 16))),
      FileItem(fileName: "graphic_illustration.gif", icon: Container(color: Colors.green[200], child: const Icon(Icons.landscape, size: 16))),
    ]);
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

class MainViewContent extends StatelessWidget {
  const MainViewContent({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MainViewModel>();
    
    return Scaffold95(
      customHeader: WindowHeader95Extended(
        title: 'guiConvert',
        onClosePressed: () => Navigator.of(context).pop(),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
        child: Column(
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Left Side
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: GroupBox95(
                            title: 'Files',
                            padding: const EdgeInsets.all(4.0),
                            child: Container(
                              color: Flutter95.white,
                              width: double.infinity,
                              child: ListView.builder(
                                padding: EdgeInsets.zero,
                                itemCount: viewModel.files.length,
                                itemBuilder: (context, index) {
                                  final file = viewModel.files[index];
                                  return ListItem95(
                                    item: file,
                                    isSelected: viewModel.selectedFile == file,
                                    onTap: () => viewModel.selectFile(file),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Button95(
                            onTap: viewModel.clearAll,
                            height: 30,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            child: const Text('CLEAR ALL'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Right Side
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Output Format Group Box
                        GroupBox95(
                          title: 'Output Format',
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(child: Checkbox95(value: viewModel.pngChecked, onChanged: viewModel.togglePng, label: 'PNG')),
                                  Expanded(child: Checkbox95(value: viewModel.jpgChecked, onChanged: viewModel.toggleJpg, label: 'JPG')),
                                  Expanded(child: Checkbox95(value: viewModel.bmpChecked, onChanged: viewModel.toggleBmp, label: 'BMP')),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(child: Checkbox95(value: viewModel.jpegChecked, onChanged: viewModel.toggleJpeg, label: 'JPEG')),
                                  Expanded(child: Checkbox95(value: viewModel.gifChecked, onChanged: viewModel.toggleGif, label: 'GiF')),
                                  const Spacer(),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Filename Group Box
                        GroupBox95(
                          title: 'Filename',
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Checkbox95(value: viewModel.preserveOriginal, onChanged: viewModel.togglePreserveOriginal, label: 'Preserve original'),
                              const SizedBox(height: 8),
                              Checkbox95(value: viewModel.saveToOriginalFolder, onChanged: viewModel.toggleSaveToOriginalFolder, label: 'Save to original folder'),
                              const SizedBox(height: 16),
                                Row(
                                  children: [
                                    const Text('Destination:', style: TextStyle(fontWeight: FontWeight.bold)),
                                    const Spacer(),
                                    Button95(onTap: viewModel.browseDestination, height: 26, child: const Text('BROWSE...')),
                                  ],
                                ),
                              const SizedBox(height: 4),
                              // Disabled-looking text field for destination
                              Container(
                                width: double.infinity,
                                height: 26,
                                decoration: Flutter95.pressedDecorationOutside.copyWith(color: Flutter95.white),
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                alignment: Alignment.centerLeft,
                                child: Text(viewModel.destination, style: Flutter95.textStyle, maxLines: 1),
                              ),
                              const SizedBox(height: 16),
                              Checkbox95(value: viewModel.serveredFolder, onChanged: viewModel.toggleServeredFolder, label: 'Servered folder'),
                            ],
                          ),
                        ),
                        const Spacer(),
                        // Action Buttons
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Button95(
                              onTap: viewModel.reset,
                              height: 36,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                              child: const Text('Reset', style: TextStyle(fontSize: 16)),
                            ),
                            const SizedBox(width: 8),
                            BlueButton95(
                              onTap: viewModel.convert,
                              height: 36,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                              child: const Text('CONVERT'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Bottom Status Bar
            Container(
              decoration: Flutter95.pressedDecorationOutside, // Creates an inset/etched panel look. Win95 status bars are separated into inset sections
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 4,
                      child: Container(
                        decoration: Flutter95.pressedDecorationOutside.copyWith(
                          border: Border(
                            left: BorderSide(color: Flutter95.grays[0], width: 1.5),
                            top: BorderSide(color: Flutter95.grays[0], width: 1.5),
                            right: const BorderSide(color: Flutter95.white, width: 1.5),
                            bottom: const BorderSide(color: Flutter95.white, width: 1.5),
                          )
                        ), // Inset panel
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        alignment: Alignment.centerLeft,
                        child: const Text('Drag and drop images to convert'),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Expanded(
                      flex: 1,
                      child: Container(
                        decoration: Flutter95.pressedDecorationOutside.copyWith(
                          border: Border(
                            left: BorderSide(color: Flutter95.grays[0], width: 1.5),
                            top: BorderSide(color: Flutter95.grays[0], width: 1.5),
                            right: const BorderSide(color: Flutter95.white, width: 1.5),
                            bottom: const BorderSide(color: Flutter95.white, width: 1.5),
                          )
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        alignment: Alignment.centerLeft,
                        child: const Text('Ready'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
