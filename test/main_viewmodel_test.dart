import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiconvert/pages/guiconvert/models/file_item.dart';
import 'package:guiconvert/pages/guiconvert/viewmodels/main_viewmodel.dart';
import 'package:image/image.dart' as img;
import 'package:iconvert/iconvert.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MainViewModel', () {
    test('starts with no selected output formats', () {
      final viewModel = MainViewModel();

      try {
        expect(viewModel.selectedOutputFormats, isEmpty);
        expect(viewModel.canConvert, isFalse);
      } finally {
        viewModel.dispose();
      }
    });

    test('converts a picked image to every supported output format', () async {
      final sourceDir = await Directory.systemTemp.createTemp(
        'guiconvert_source_',
      );
      final outputDir = await Directory.systemTemp.createTemp(
        'guiconvert_output_',
      );
      final input = File(p.join(sourceDir.path, 'sample.png'));
      final viewModel = MainViewModel();

      try {
        await input.writeAsBytes(_testPngBytes(width: 640, height: 480));
        await viewModel.addFilePaths([input.path]);
        viewModel.setDestination(outputDir.path);

        for (final format in ImageFormat.values) {
          viewModel.setOutputFormat(format, true);
        }

        expect(viewModel.canConvert, isTrue);

        await viewModel.convert();

        expect(viewModel.lastError, isNull);
        expect(viewModel.files.single.status, FileItemStatus.converted);

        for (final format in ImageFormat.values) {
          final output = File(
            p.join(outputDir.path, 'sample.${format.extension}'),
          );
          expect(
            await output.exists(),
            isTrue,
            reason: 'Expected ${format.extension} export to exist',
          );
        }
      } finally {
        viewModel.dispose();
        if (await sourceDir.exists()) await sourceDir.delete(recursive: true);
        if (await outputDir.exists()) await outputDir.delete(recursive: true);
      }
    });

    test('converts multiple files concurrently', () async {
      final sourceDir = await Directory.systemTemp.createTemp(
        'guiconvert_concurrent_source_',
      );
      final outputDir = await Directory.systemTemp.createTemp(
        'guiconvert_concurrent_output_',
      );
      final converter = _DelayedImageConverter(
        delay: const Duration(milliseconds: 50),
      );
      final viewModel = MainViewModel(
        converter: converter,
        maxParallelConversions: 3,
      );

      try {
        final inputs = [
          for (var index = 0; index < 3; index++) File(p.join(sourceDir.path, 'sample_$index.png')),
        ];

        for (final input in inputs) {
          await input.writeAsBytes(_testPngBytes());
        }

        await viewModel.addFilePaths(inputs.map((file) => file.path));
        viewModel.setDestination(outputDir.path);
        viewModel.setOutputFormat(ImageFormat.png, true);

        await viewModel.convert();

        expect(converter.maxActiveConversions, greaterThan(1));
        expect(
          viewModel.files.map((file) => file.status),
          everyElement(FileItemStatus.converted),
        );

        for (final input in inputs) {
          final output = File(
            p.join(
              outputDir.path,
              '${p.basenameWithoutExtension(input.path)}.png',
            ),
          );
          expect(await output.exists(), isTrue);
        }
      } finally {
        viewModel.dispose();
        if (await sourceDir.exists()) await sourceDir.delete(recursive: true);
        if (await outputDir.exists()) await outputDir.delete(recursive: true);
      }
    });

    test('marks each file when its conversion finishes', () async {
      final sourceDir = await Directory.systemTemp.createTemp(
        'guiconvert_progress_source_',
      );
      final outputDir = await Directory.systemTemp.createTemp(
        'guiconvert_progress_output_',
      );
      final fast = File(p.join(sourceDir.path, 'fast.png'));
      final slow = File(p.join(sourceDir.path, 'slow.png'));
      final converter = _DelayedImageConverter(
        delay: const Duration(milliseconds: 250),
        delaysByBaseName: const {
          'fast.png': Duration(milliseconds: 20),
        },
      );
      final viewModel = MainViewModel(
        converter: converter,
        maxParallelConversions: 2,
      );
      final observedStatuses = <List<FileItemStatus>>[];

      void recordStatuses() {
        observedStatuses.add(
          viewModel.files.map((file) => file.status).toList(),
        );
      }

      try {
        await fast.writeAsBytes(_testPngBytes());
        await slow.writeAsBytes(_testPngBytes());
        await viewModel.addFilePaths([fast.path, slow.path]);
        viewModel.setDestination(outputDir.path);
        viewModel.setOutputFormat(ImageFormat.png, true);
        viewModel.addListener(recordStatuses);

        final conversion = viewModel.convert();
        await Future<void>.delayed(const Duration(milliseconds: 100));

        expect(
          observedStatuses.any(
            (statuses) => statuses.contains(FileItemStatus.converted) && statuses.contains(FileItemStatus.converting),
          ),
          isTrue,
        );

        await conversion;

        expect(
          viewModel.files.map((file) => file.status),
          everyElement(FileItemStatus.converted),
        );
      } finally {
        viewModel.removeListener(recordStatuses);
        viewModel.dispose();
        if (await sourceDir.exists()) await sourceDir.delete(recursive: true);
        if (await outputDir.exists()) await outputDir.delete(recursive: true);
      }
    });

    test('removes and renames imported files', () async {
      final sourceDir = await Directory.systemTemp.createTemp(
        'guiconvert_rename_',
      );
      final first = File(p.join(sourceDir.path, 'first.png'));
      final second = File(p.join(sourceDir.path, 'second.png'));
      final viewModel = MainViewModel();

      try {
        await first.writeAsBytes(_testPngBytes());
        await second.writeAsBytes(_testPngBytes());
        await viewModel.addFilePaths([first.path, second.path]);

        expect(viewModel.renameSelectedFile('hero image'), isTrue);
        expect(viewModel.files.first.exportName, 'hero image');

        expect(viewModel.batchRename('batch'), isTrue);
        expect(viewModel.files.map((file) => file.exportName), [
          'batch_1',
          'batch_2',
        ]);

        viewModel.removeFile(viewModel.files.first);
        expect(viewModel.files, hasLength(1));
        expect(viewModel.selectedFile, isNotNull);
      } finally {
        viewModel.dispose();
        if (await sourceDir.exists()) await sourceDir.delete(recursive: true);
      }
    });

    test('exports selected formats into a zip file', () async {
      final sourceDir = await Directory.systemTemp.createTemp(
        'guiconvert_zip_source_',
      );
      final outputDir = await Directory.systemTemp.createTemp(
        'guiconvert_zip_output_',
      );
      final input = File(p.join(sourceDir.path, 'sample.png'));
      final zipFile = File(p.join(outputDir.path, 'exports.zip'));
      final viewModel = MainViewModel();

      try {
        await input.writeAsBytes(_testPngBytes());
        await viewModel.addFilePaths([input.path]);
        expect(viewModel.renameSelectedFile('renamed'), isTrue);

        for (final format in ImageFormat.values) {
          viewModel.setOutputFormat(format, format == ImageFormat.png);
        }
        viewModel.setZipPath(zipFile.path);

        await viewModel.convert();

        expect(viewModel.lastError, isNull);
        expect(await zipFile.exists(), isTrue);

        final archive = ZipDecoder().decodeBytes(await zipFile.readAsBytes());
        expect(archive.findFile('renamed.png'), isNotNull);
      } finally {
        viewModel.dispose();
        if (await sourceDir.exists()) await sourceDir.delete(recursive: true);
        if (await outputDir.exists()) await outputDir.delete(recursive: true);
      }
    });

    test('continues converting other files after one file fails', () async {
      final sourceDir = await Directory.systemTemp.createTemp(
        'guiconvert_partial_source_',
      );
      final outputDir = await Directory.systemTemp.createTemp(
        'guiconvert_partial_output_',
      );
      final good = File(p.join(sourceDir.path, 'good.png'));
      final bad = File(p.join(sourceDir.path, 'bad.png'));
      final viewModel = MainViewModel();

      try {
        await good.writeAsBytes(_testPngBytes());
        await bad.writeAsBytes([0, 1, 2, 3]);
        await viewModel.addFilePaths([good.path, bad.path]);
        viewModel.setDestination(outputDir.path);

        for (final format in ImageFormat.values) {
          viewModel.setOutputFormat(format, format == ImageFormat.png);
        }

        await viewModel.convert();

        expect(await File(p.join(outputDir.path, 'good.png')).exists(), isTrue);
        expect(viewModel.lastError, isNotNull);
        expect(viewModel.lastDetails.join('\n'), contains('bad.png'));
        expect(
          viewModel.files.map((file) => file.status),
          containsAll([FileItemStatus.converted, FileItemStatus.failed]),
        );
      } finally {
        viewModel.dispose();
        if (await sourceDir.exists()) await sourceDir.delete(recursive: true);
        if (await outputDir.exists()) await outputDir.delete(recursive: true);
      }
    });

    test('rejects unsupported input files before conversion', () async {
      final sourceDir = await Directory.systemTemp.createTemp(
        'guiconvert_invalid_',
      );
      final input = File(p.join(sourceDir.path, 'notes.txt'));
      final viewModel = MainViewModel();

      try {
        await input.writeAsString('not an image');
        await viewModel.addFilePaths([input.path]);

        expect(viewModel.files, isEmpty);
        expect(viewModel.lastError, contains('unsupported'));
        expect(viewModel.hasDetails, isTrue);
      } finally {
        viewModel.dispose();
        if (await sourceDir.exists()) await sourceDir.delete(recursive: true);
      }
    });

    test('does not overwrite source files when exporting in place', () async {
      final sourceDir = await Directory.systemTemp.createTemp(
        'guiconvert_in_place_',
      );
      final input = File(p.join(sourceDir.path, 'sample.png'));
      final viewModel = MainViewModel();

      try {
        final originalBytes = _testPngBytes();
        await input.writeAsBytes(originalBytes);
        await viewModel.addFilePaths([input.path]);

        for (final format in ImageFormat.values) {
          viewModel.setOutputFormat(format, format == ImageFormat.png);
        }
        viewModel.toggleSaveToOriginalFolder(true);

        await viewModel.convert();

        expect(await input.readAsBytes(), originalBytes);
        expect(
          await File(p.join(sourceDir.path, 'sample_1.png')).exists(),
          isTrue,
        );
      } finally {
        viewModel.dispose();
        if (await sourceDir.exists()) await sourceDir.delete(recursive: true);
      }
    });
  });
}

Uint8List _testPngBytes({int width = 8, int height = 8}) {
  final image = img.Image(width: width, height: height, numChannels: 4);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      image.setPixelRgba(x, y, x % 255, y % 255, 180, 255);
    }
  }

  return Uint8List.fromList(img.encodePng(image));
}

class _DelayedImageConverter extends ImageConverter {
  _DelayedImageConverter({
    required this.delay,
    this.delaysByBaseName = const {},
  });

  final Duration delay;
  final Map<String, Duration> delaysByBaseName;
  var _activeConversions = 0;
  var maxActiveConversions = 0;

  @override
  Future<void> convertFile({
    required String inputPath,
    required String outputPath,
    ConvertOptions? options,
  }) async {
    _activeConversions++;
    if (_activeConversions > maxActiveConversions) {
      maxActiveConversions = _activeConversions;
    }

    try {
      await Future<void>.delayed(delaysByBaseName[p.basename(inputPath)] ?? delay);
      await File(outputPath).writeAsBytes(await File(inputPath).readAsBytes());
    } finally {
      _activeConversions--;
    }
  }
}
