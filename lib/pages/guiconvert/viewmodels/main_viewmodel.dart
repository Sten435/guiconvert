import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive.dart';
import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:guiconvert/pages/guiconvert/models/file_item.dart';
import 'package:iconvert/iconvert.dart';
import 'package:path/path.dart' as p;

int _defaultMaxParallelConversions() {
  final workers = Platform.numberOfProcessors ~/ 2;
  if (workers <= 1) return 1;
  if (workers >= 3) return 3;
  return workers;
}

class MainViewModel extends ChangeNotifier {
  MainViewModel({
    ImageConverter converter = const ImageConverter(),
    bool? useWorkerIsolates,
    int? maxParallelConversions,
  }) : _converter = converter,
       _useWorkerIsolates = useWorkerIsolates ?? converter.runtimeType == ImageConverter,
       _maxParallelConversions = maxParallelConversions ?? _defaultMaxParallelConversions();

  final ImageConverter _converter;
  final bool _useWorkerIsolates;
  final int _maxParallelConversions;

  List<FileItem> _files = [];
  String? _selectedPath;
  bool _isConverting = false;
  bool _disposed = false;

  final Map<ImageFormat, bool> _selectedFormats = {
    for (final format in ImageFormat.values) format: false,
  };

  bool _preserveOriginal = true;
  ExportMode _exportMode = ExportMode.folder;
  String _destination = '';
  String _zipPath = '';
  String _statusMessage = 'Ready';
  String? _lastError;
  List<String> _lastDetails = const [];

  List<FileItem> get files => List.unmodifiable(_files);

  FileItem? get selectedFile {
    final selectedPath = _selectedPath;
    if (selectedPath == null) return null;

    for (final file in _files) {
      if (file.path == selectedPath) return file;
    }

    return null;
  }

  List<ImageFormat> get outputFormats => ImageFormat.values;
  List<ImageFormat> get selectedOutputFormats => ImageFormat.values.where((format) => _selectedFormats[format] ?? false).toList(growable: false);

  bool get preserveOriginal => _preserveOriginal;
  bool get saveToOriginalFolder => _exportMode == ExportMode.originalFolders;
  bool get exportToZip => _exportMode == ExportMode.zip;
  bool get isConverting => _isConverting;
  bool get hasFiles => _files.isNotEmpty;
  bool get hasDestination => _destination.trim().isNotEmpty;
  bool get hasZipPath => _zipPath.trim().isNotEmpty;
  bool get hasDetails => _lastDetails.isNotEmpty;
  bool get canConvert =>
      !_isConverting &&
      hasFiles &&
      selectedOutputFormats.isNotEmpty &&
      switch (_exportMode) {
        ExportMode.folder => hasDestination,
        ExportMode.originalFolders => true,
        ExportMode.zip => hasZipPath,
      };

  ExportMode get exportMode => _exportMode;
  String get destination => _destination;
  String get zipPath => _zipPath;
  String get statusMessage => _statusMessage;
  String? get lastError => _lastError;
  List<String> get lastDetails => List.unmodifiable(_lastDetails);
  String get detailsText => _lastDetails.join('\n');

  bool isFormatSelected(ImageFormat format) {
    return _selectedFormats[format] ?? false;
  }

  Future<void> pickFiles() async {
    if (_isConverting) return;

    try {
      final result = await FilePicker.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: ImageConverter.supportedInputFormats,
        dialogTitle: 'Choose image files',
        lockParentWindow: true,
      );

      if (result == null) {
        _setStatus('File selection cancelled.');
        return;
      }

      await addFilePaths(result.paths.whereType<String>());
    } catch (error) {
      _setError(
        'Could not open file picker.',
        details: ['Could not open file picker: ${_friendlyError(error)}'],
      );
    }
  }

  Future<void> addDroppedFiles(List<XFile> files) {
    return addFilePaths(files.map((file) => file.path));
  }

  Future<void> addFilePaths(Iterable<String> paths) async {
    if (_isConverting) return;

    final inputPaths = paths.map(_normalizePath).where((path) => path.isNotEmpty).toList(growable: false);

    if (inputPaths.isEmpty) {
      _setStatus('No files selected.');
      return;
    }

    var duplicates = 0;
    var missing = 0;
    var unsupported = 0;
    final skippedDetails = <String>[];
    final added = <FileItem>[];
    final knownPaths = _files.map((file) => _pathKey(file.path)).toSet();

    for (final path in inputPaths) {
      final type = await FileSystemEntity.type(path, followLinks: true);
      if (type != FileSystemEntityType.file) {
        missing++;
        skippedDetails.add('Invalid path: $path');
        continue;
      }

      final extension = _extensionOf(path);
      if (!ImageConverter.supportedInputFormats.contains(extension)) {
        unsupported++;
        skippedDetails.add('Unsupported file type: $path');
        continue;
      }

      final key = _pathKey(path);
      if (knownPaths.contains(key)) {
        duplicates++;
        skippedDetails.add('Duplicate file skipped: $path');
        continue;
      }

      knownPaths.add(key);
      added.add(
        FileItem(
          path: path,
          fileName: p.basename(path),
          extension: extension,
          exportName: _safeBaseName(p.basenameWithoutExtension(path)),
        ),
      );
    }

    if (added.isNotEmpty) {
      _files = [..._files, ...added];
      _selectedPath ??= _files.first.path;
    }

    final status = _addFilesStatus(
      addedCount: added.length,
      duplicates: duplicates,
      missing: missing,
      unsupported: unsupported,
    );

    if (added.isEmpty && skippedDetails.isNotEmpty) {
      _setError(status, details: skippedDetails);
    } else {
      _statusMessage = status;
      _lastError = null;
      _lastDetails = skippedDetails;
      _safeNotifyListeners();
    }
  }

  void selectFile(FileItem item) {
    _selectedPath = item.path;
    _safeNotifyListeners();
  }

  void removeFile(FileItem item) {
    if (_isConverting) return;

    final selectedRemoved = _selectedPath == item.path;
    _files = [
      for (final file in _files)
        if (file.path != item.path) file,
    ];

    if (_files.isEmpty) {
      _selectedPath = null;
    } else if (selectedRemoved) {
      _selectedPath = _files.first.path;
    }

    _setStatus('Removed ${item.fileName}.');
  }

  void clearAll() {
    if (_isConverting) return;

    _files = [];
    _selectedPath = null;
    _setStatus('File list cleared.');
  }

  void setOutputFormat(ImageFormat format, bool selected) {
    _selectedFormats[format] = selected;
    if (selectedOutputFormats.isEmpty) {
      _setError('Select at least one output format.');
      return;
    }

    _setStatus('Ready');
  }

  void toggleFormat(ImageFormat format, bool? value) {
    setOutputFormat(format, value ?? false);
  }

  void togglePreserveOriginal(bool? value) {
    _preserveOriginal = value ?? false;
    _setStatus(
      _preserveOriginal ? 'Export names will be used as entered.' : 'Export names will include a suffix.',
    );
  }

  void setExportMode(ExportMode mode) {
    _exportMode = mode;
    _setStatus(switch (mode) {
      ExportMode.folder => hasDestination ? 'Exports will use the selected folder.' : 'Choose an export folder.',
      ExportMode.originalFolders => 'Exports will be saved beside each original file.',
      ExportMode.zip => hasZipPath ? 'Exports will be zipped.' : 'Choose a ZIP file.',
    });
  }

  void toggleSaveToOriginalFolder(bool? value) {
    setExportMode((value ?? false) ? ExportMode.originalFolders : ExportMode.folder);
  }

  void setDestination(String destination) {
    _destination = _normalizePath(destination);
    _exportMode = ExportMode.folder;
    _setStatus(
      hasDestination ? 'Destination selected.' : 'Choose an export folder.',
    );
  }

  void setZipPath(String path) {
    _zipPath = _ensureZipExtension(_normalizePath(path));
    _exportMode = ExportMode.zip;
    _setStatus(hasZipPath ? 'ZIP destination selected.' : 'Choose a ZIP file.');
  }

  Future<void> browseDestination() async {
    if (_isConverting) return;

    try {
      final selectedDirectory = await FilePicker.getDirectoryPath(
        dialogTitle: 'Choose export destination',
        initialDirectory: hasDestination ? _destination : null,
        lockParentWindow: true,
      );

      if (selectedDirectory == null) {
        _setStatus('Destination selection cancelled.');
        return;
      }

      setDestination(selectedDirectory);
    } catch (error) {
      _setError(
        'Could not open folder picker.',
        details: ['Could not open folder picker: ${_friendlyError(error)}'],
      );
    }
  }

  Future<void> browseZipDestination() async {
    if (_isConverting) return;

    try {
      final selectedPath = await FilePicker.saveFile(
        dialogTitle: 'Choose ZIP export file',
        fileName: 'guiconvert_exports.zip',
        initialDirectory: hasDestination ? _destination : null,
        type: FileType.custom,
        allowedExtensions: const ['zip'],
        lockParentWindow: true,
      );

      if (selectedPath == null) {
        _setStatus('ZIP selection cancelled.');
        return;
      }

      setZipPath(selectedPath);
    } catch (error) {
      _setError(
        'Could not open ZIP picker.',
        details: ['Could not open ZIP picker: ${_friendlyError(error)}'],
      );
    }
  }

  bool renameFile(FileItem item, String exportName) {
    if (_isConverting) return false;

    final cleanName = _cleanExportName(exportName);
    if (cleanName == null) return false;

    _files = [
      for (final file in _files)
        file.path == item.path
            ? file.copyWith(
                exportName: cleanName,
                status: FileItemStatus.queued,
                message: null,
              )
            : file,
    ];
    _setStatus('Renamed ${item.fileName}.');
    return true;
  }

  bool renameSelectedFile(String exportName) {
    final file = selectedFile;
    if (file == null) {
      _setError('Select a file before renaming.');
      return false;
    }

    return renameFile(file, exportName);
  }

  bool batchRename(String baseName) {
    if (_isConverting) return false;

    final cleanName = _cleanExportName(baseName);
    if (cleanName == null) return false;

    final padWidth = _files.length.toString().length;
    var index = 0;
    _files = [
      for (final file in _files)
        file.copyWith(
          exportName: _files.length == 1 ? cleanName : '${cleanName}_${(++index).toString().padLeft(padWidth, '0')}',
          status: FileItemStatus.queued,
          message: null,
        ),
    ];
    _setStatus('Batch renamed ${_files.length} file(s).');
    return true;
  }

  void resetNamesToOriginal() {
    if (_isConverting) return;

    _files = [
      for (final file in _files)
        file.copyWith(
          exportName: _safeBaseName(p.basenameWithoutExtension(file.path)),
          status: FileItemStatus.queued,
          message: null,
        ),
    ];
    _setStatus('Export names reset.');
  }

  void reset() {
    if (_isConverting) return;

    for (final format in ImageFormat.values) {
      _selectedFormats[format] = false;
    }

    _preserveOriginal = true;
    _exportMode = ExportMode.folder;
    _destination = '';
    _zipPath = '';
    _files = [
      for (final file in _files) file.copyWith(status: FileItemStatus.queued, message: null),
    ];
    _setStatus('Settings reset.');
  }

  Future<void> convert() async {
    if (_isConverting) return;

    final formats = selectedOutputFormats;
    final validationError = await _validateConversionRequest(formats);
    if (validationError != null) {
      _setError(validationError);
      return;
    }

    _isConverting = true;
    _lastError = null;
    _lastDetails = const [];
    _statusMessage = 'Converting ${_files.length} file(s)...';
    _files = [
      for (final file in _files) file.copyWith(status: FileItemStatus.converting, message: null),
    ];
    _safeNotifyListeners();
    await Future<void>.delayed(Duration.zero);

    final result = _exportMode == ExportMode.zip ? await _convertToZip(formats) : await _convertToFiles(formats);

    _isConverting = false;
    _applyConversionResult(result);
    _safeNotifyListeners();
  }

  Future<_ConversionResult> _convertToFiles(List<ImageFormat> formats) async {
    final filesToConvert = List<FileItem>.from(_files);
    final reservedOutputPaths = <String>{};
    final preparedConversions = <_PreparedFileConversion>[];
    final completedResults = <_FileConversionResult>[];
    var completedFiles = 0;

    for (final file in filesToConvert) {
      final prepared = await _prepareFileConversion(
        file,
        formats,
        reservedOutputPaths,
      );

      if (prepared.exports.isEmpty) {
        completedResults.add(prepared.initialResult);
        completedFiles++;
        _replaceFile(
          file.path,
          prepared.initialResult.failures == 0 ? FileItemStatus.converted : FileItemStatus.failed,
          _fileResultMessage(prepared.initialResult),
        );
        _statusMessage = _conversionProgressMessage(
          completedFiles,
          filesToConvert.length,
        );
        _safeNotifyListeners();
      } else {
        preparedConversions.add(prepared);
      }
    }

    final conversionResults = await _runBounded(
      preparedConversions
          .map((prepared) {
            return () async {
              final fileResult = await _convertPreparedFileToFiles(prepared);
              _replaceFile(
                prepared.file.path,
                fileResult.failures == 0 ? FileItemStatus.converted : FileItemStatus.failed,
                _fileResultMessage(fileResult),
              );
              completedFiles++;
              _statusMessage = _conversionProgressMessage(
                completedFiles,
                filesToConvert.length,
              );
              _safeNotifyListeners();
              return fileResult;
            };
          })
          .toList(growable: false),
    );
    completedResults.addAll(conversionResults);

    var successfulExports = 0;
    var failedExports = 0;
    final failures = <String>[];
    for (final result in completedResults) {
      successfulExports += result.successes;
      failedExports += result.failures;
      failures.addAll(result.details);
    }

    return _ConversionResult(
      successes: successfulExports,
      failures: failedExports,
      details: failures,
    );
  }

  Future<_PreparedFileConversion> _prepareFileConversion(
    FileItem file,
    List<ImageFormat> formats,
    Set<String> reservedOutputPaths,
  ) async {
    final sourceError = await _validateSourceFile(file);
    if (sourceError != null) {
      return _PreparedFileConversion(
        file: file,
        exports: const [],
        initialResult: _FileConversionResult(
          successes: 0,
          failures: formats.length,
          details: [sourceError],
        ),
      );
    }

    var failures = 0;
    final details = <String>[];
    final exports = <_PlannedFileExport>[];
    final outputDirectory = _exportMode == ExportMode.originalFolders ? p.dirname(file.path) : _destination;

    for (final format in formats) {
      try {
        await _ensureDirectoryUsable(outputDirectory);
        final outputPath = await _nextAvailableOutputPath(
          file: file,
          outputDirectory: outputDirectory,
          outputFormat: format,
          reservedOutputPaths: reservedOutputPaths,
        );

        exports.add(
          _PlannedFileExport(
            format: format,
            outputPath: outputPath,
          ),
        );
      } catch (error) {
        failures++;
        details.add(
          '${file.fileName} -> ${format.extension}: ${_friendlyError(error)}',
        );
      }
    }

    return _PreparedFileConversion(
      file: file,
      exports: exports,
      initialResult: _FileConversionResult(
        successes: 0,
        failures: failures,
        details: details,
      ),
    );
  }

  Future<_FileConversionResult> _convertPreparedFileToFiles(
    _PreparedFileConversion prepared,
  ) async {
    final file = prepared.file;
    var successes = prepared.initialResult.successes;
    var failures = prepared.initialResult.failures;
    final details = [...prepared.initialResult.details];

    if (_useWorkerIsolates) {
      final request = _FileExportBatchIsolateRequest(
        inputPath: file.path,
        fileName: file.fileName,
        exports: prepared.exports,
        options: _converter.defaultOptions,
      );
      final isolateResult = await Isolate.run(
        () => _convertFileExportsInIsolate(request),
      );

      return _FileConversionResult(
        successes: successes + isolateResult.successes,
        failures: failures + isolateResult.failures,
        details: [...details, ...isolateResult.details],
      );
    }

    for (final export in prepared.exports) {
      try {
        await _converter.convertFile(
          inputPath: file.path,
          outputPath: export.outputPath,
        );
        successes++;
      } catch (error) {
        failures++;
        details.add(
          '${file.fileName} -> ${export.format.extension}: ${_friendlyError(error)}',
        );
      }
    }

    return _FileConversionResult(
      successes: successes,
      failures: failures,
      details: details,
    );
  }

  Future<List<T>> _runBounded<T>(List<Future<T> Function()> tasks) async {
    if (tasks.isEmpty) return <T>[];

    final results = List<T?>.filled(tasks.length, null);
    var nextTask = 0;

    Future<void> runWorker() async {
      while (true) {
        final taskIndex = nextTask;
        nextTask++;
        if (taskIndex >= tasks.length) return;

        results[taskIndex] = await tasks[taskIndex]();
      }
    }

    final workerCount = tasks.length < _maxParallelConversions ? tasks.length : _maxParallelConversions;
    await Future.wait([
      for (var index = 0; index < workerCount; index++) runWorker(),
    ]);

    return [
      for (final result in results) result as T,
    ];
  }

  Future<_ZipFileConversionResult> _convertPreparedFileToZip(
    _PreparedZipConversion prepared,
  ) {
    if (_useWorkerIsolates) {
      final request = _ZipFileIsolateRequest(
        inputPath: prepared.file.path,
        fileName: prepared.file.fileName,
        outputBaseName: _outputBaseName(prepared.file),
        formats: prepared.formats,
        options: _converter.defaultOptions,
      );
      return Isolate.run(() => _convertZipFileInIsolate(request));
    }

    return _convertPreparedFileToZipOnMainIsolate(prepared);
  }

  Future<_ZipFileConversionResult> _convertPreparedFileToZipOnMainIsolate(
    _PreparedZipConversion prepared,
  ) async {
    final file = prepared.file;
    var successes = 0;
    var failures = 0;
    final details = <String>[];
    final archiveFiles = <_PendingArchiveFile>[];

    Uint8List inputBytes;
    try {
      inputBytes = Uint8List.fromList(await File(file.path).readAsBytes());
    } catch (error) {
      for (final format in prepared.formats) {
        failures++;
        details.add(
          '${file.fileName} -> ${format.extension}: ${_friendlyError(error)}',
        );
      }

      return _ZipFileConversionResult(
        fileResult: _FileConversionResult(
          successes: successes,
          failures: failures,
          details: details,
        ),
        archiveFiles: const [],
      );
    }

    for (final format in prepared.formats) {
      try {
        final outputBytes = _converter.convert(
          inputBytes: inputBytes,
          outputFormat: format,
        );

        archiveFiles.add(
          _PendingArchiveFile(
            candidateName: '${_outputBaseName(file)}.${format.extension}',
            bytes: outputBytes,
          ),
        );
        successes++;
      } catch (error) {
        failures++;
        details.add(
          '${file.fileName} -> ${format.extension}: ${_friendlyError(error)}',
        );
      }
    }

    return _ZipFileConversionResult(
      fileResult: _FileConversionResult(
        successes: successes,
        failures: failures,
        details: details,
      ),
      archiveFiles: archiveFiles,
    );
  }

  Future<_ConversionResult> _convertToZip(List<ImageFormat> formats) async {
    final archiveNames = <String>{};
    final archiveFiles = <_PendingArchiveFile>[];
    final filesToConvert = List<FileItem>.from(_files);
    final preparedConversions = <_PreparedZipConversion>[];
    final completedResults = <_ZipFileConversionResult>[];
    var completedFiles = 0;

    for (final file in filesToConvert) {
      final sourceError = await _validateSourceFile(file);
      if (sourceError != null) {
        final fileResult = _FileConversionResult(
          successes: 0,
          failures: formats.length,
          details: [sourceError],
        );
        completedResults.add(
          _ZipFileConversionResult(
            fileResult: fileResult,
            archiveFiles: const [],
          ),
        );
        _replaceFile(
          file.path,
          FileItemStatus.failed,
          _fileResultMessage(fileResult),
        );
        completedFiles++;
        _statusMessage = _conversionProgressMessage(
          completedFiles,
          filesToConvert.length,
        );
        _safeNotifyListeners();
        continue;
      }

      preparedConversions.add(
        _PreparedZipConversion(
          file: file,
          formats: formats,
        ),
      );
    }

    final conversionResults = await _runBounded(
      preparedConversions
          .map((prepared) {
            return () async {
              final zipResult = await _convertPreparedFileToZip(prepared);
              final fileResult = zipResult.fileResult;
              _replaceFile(
                prepared.file.path,
                fileResult.failures == 0 ? FileItemStatus.converted : FileItemStatus.failed,
                _fileResultMessage(fileResult),
              );
              completedFiles++;
              _statusMessage = _conversionProgressMessage(
                completedFiles,
                filesToConvert.length,
              );
              _safeNotifyListeners();
              return zipResult;
            };
          })
          .toList(growable: false),
    );
    completedResults.addAll(conversionResults);

    var successfulExports = 0;
    var failedExports = 0;
    final failures = <String>[];
    for (final result in completedResults) {
      successfulExports += result.fileResult.successes;
      failedExports += result.fileResult.failures;
      failures.addAll(result.fileResult.details);

      for (final archiveFile in result.archiveFiles) {
        final archiveName = _uniqueArchiveName(
          archiveFile.candidateName,
          archiveNames,
        );
        archiveFiles.add(
          _PendingArchiveFile(
            candidateName: archiveName,
            bytes: archiveFile.bytes,
          ),
        );
        archiveNames.add(archiveName);
      }
    }

    if (archiveFiles.isNotEmpty) {
      try {
        final zipPath = _ensureZipExtension(_zipPath);
        await _ensureDirectoryUsable(p.dirname(zipPath));
        await _writeZipArchive(zipPath, archiveFiles);
      } catch (error) {
        failedExports += successfulExports;
        failures.add('ZIP write failed: ${_friendlyError(error)}');
        successfulExports = 0;
      }
    }

    return _ConversionResult(
      successes: successfulExports,
      failures: failedExports,
      details: failures,
    );
  }

  Future<void> _writeZipArchive(
    String zipPath,
    List<_PendingArchiveFile> archiveFiles,
  ) {
    if (_useWorkerIsolates) {
      final request = _ZipWriteIsolateRequest(
        zipPath: zipPath,
        archiveFiles: archiveFiles,
      );
      return Isolate.run(() => _writeZipArchiveInIsolate(request));
    }

    final archive = Archive();
    for (final archiveFile in archiveFiles) {
      archive.addFile(
        ArchiveFile.bytes(archiveFile.candidateName, archiveFile.bytes),
      );
    }
    final encoded = ZipEncoder().encode(archive);
    return File(zipPath).writeAsBytes(encoded, flush: true);
  }

  Future<String?> _validateConversionRequest(List<ImageFormat> formats) async {
    if (_files.isEmpty) {
      return 'Add at least one image file before converting.';
    }

    if (formats.isEmpty) {
      return 'Select at least one output format.';
    }

    for (final file in _files) {
      final exportName = _cleanExportName(file.exportName, notify: false);
      if (exportName == null) {
        return 'Fix empty or invalid export names before converting.';
      }
    }

    switch (_exportMode) {
      case ExportMode.folder:
        if (!hasDestination) {
          return 'Choose an export folder.';
        }
        final destinationType = await FileSystemEntity.type(
          _destination,
          followLinks: true,
        );
        if (destinationType == FileSystemEntityType.file) {
          return 'Destination is a file. Choose a folder instead.';
        }
      case ExportMode.originalFolders:
        return null;
      case ExportMode.zip:
        if (!hasZipPath) {
          return 'Choose a ZIP export file.';
        }
        final zipType = await FileSystemEntity.type(
          _ensureZipExtension(_zipPath),
          followLinks: true,
        );
        if (zipType == FileSystemEntityType.directory) {
          return 'ZIP destination is a folder. Choose a file instead.';
        }
    }

    return null;
  }

  Future<String?> _validateSourceFile(FileItem file) async {
    final sourceType = await FileSystemEntity.type(
      file.path,
      followLinks: true,
    );

    if (sourceType != FileSystemEntityType.file) {
      return '${file.fileName}: source file no longer exists';
    }

    return null;
  }

  Future<void> _ensureDirectoryUsable(String directoryPath) async {
    final type = await FileSystemEntity.type(directoryPath, followLinks: true);
    if (type == FileSystemEntityType.file) {
      throw ImageConvertException('Destination is a file: $directoryPath');
    }

    final directory = Directory(directoryPath);
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
  }

  Future<String> _nextAvailableOutputPath({
    required FileItem file,
    required String outputDirectory,
    required ImageFormat outputFormat,
    required Set<String> reservedOutputPaths,
  }) async {
    final outputBaseName = _outputBaseName(file);
    final extension = '.${outputFormat.extension}';
    final candidate = p.join(outputDirectory, '$outputBaseName$extension');

    if (await _reserveOutputPath(
      candidate,
      file.path,
      reservedOutputPaths,
    )) {
      return candidate;
    }

    var index = 1;
    while (true) {
      final suffixed = p.join(
        outputDirectory,
        '${outputBaseName}_$index$extension',
      );
      if (await _reserveOutputPath(
        suffixed,
        file.path,
        reservedOutputPaths,
      )) {
        return suffixed;
      }
      index++;
    }
  }

  Future<bool> _reserveOutputPath(
    String outputPath,
    String inputPath,
    Set<String> reservedOutputPaths,
  ) async {
    final key = _pathKey(outputPath);
    if (reservedOutputPaths.contains(key)) {
      return false;
    }

    if (await _pathConflicts(outputPath, inputPath)) {
      return false;
    }

    reservedOutputPaths.add(key);
    return true;
  }

  Future<bool> _pathConflicts(String outputPath, String inputPath) async {
    if (_pathKey(outputPath) == _pathKey(inputPath)) {
      return true;
    }

    return File(outputPath).exists();
  }

  String _outputBaseName(FileItem file) {
    final exportName = _safeBaseName(file.exportName);
    return _preserveOriginal ? exportName : '${exportName}_converted';
  }

  String _uniqueArchiveName(String candidate, Set<String> usedNames) {
    if (!usedNames.contains(candidate)) {
      return candidate;
    }

    final extension = p.extension(candidate);
    final baseName = p.basenameWithoutExtension(candidate);
    var index = 1;
    while (true) {
      final name =
          '$baseName'
          '_$index$extension';
      if (!usedNames.contains(name)) return name;
      index++;
    }
  }

  void _replaceFile(String path, FileItemStatus status, String? message) {
    _files = [
      for (final file in _files) file.path == path ? file.copyWith(status: status, message: message) : file,
    ];
  }

  void _applyConversionResult(_ConversionResult result) {
    if (result.failures == 0) {
      _statusMessage = 'Converted ${result.successes} export(s).';
      _lastError = null;
      _lastDetails = const [];
    } else if (result.successes > 0) {
      _statusMessage = 'Converted ${result.successes} export(s), ${result.failures} failed.';
      _lastError = _statusMessage;
      _lastDetails = result.details;
    } else {
      _statusMessage = 'Conversion failed.';
      _lastError = _statusMessage;
      _lastDetails = result.details;
    }
  }

  String _fileResultMessage(_FileConversionResult result) {
    if (result.failures == 0) {
      return 'Exported ${result.successes} format(s).';
    }

    if (result.successes > 0) {
      return 'Exported ${result.successes} format(s), ${result.failures} failed.';
    }

    return result.details.isEmpty ? 'Conversion failed.' : result.details.first;
  }

  String _conversionProgressMessage(int completedFiles, int totalFiles) {
    return 'Processed $completedFiles of $totalFiles file(s)...';
  }

  String _addFilesStatus({
    required int addedCount,
    required int duplicates,
    required int missing,
    required int unsupported,
  }) {
    final skipped = duplicates + missing + unsupported;
    final parts = <String>[];

    if (addedCount > 0) {
      parts.add('Added $addedCount file${addedCount == 1 ? '' : 's'}');
    }
    if (duplicates > 0) {
      parts.add('$duplicates duplicate${duplicates == 1 ? '' : 's'}');
    }
    if (unsupported > 0) {
      parts.add('$unsupported unsupported');
    }
    if (missing > 0) {
      parts.add('$missing invalid');
    }

    if (parts.isEmpty) return 'No files added.';
    if (addedCount > 0 && skipped > 0) {
      return '${parts.first}; skipped ${parts.skip(1).join(', ')}.';
    }

    return '${parts.join(', ')}.';
  }

  void _setStatus(String message) {
    _statusMessage = message;
    _lastError = null;
    _lastDetails = const [];
    _safeNotifyListeners();
  }

  void _setError(String message, {List<String> details = const []}) {
    _statusMessage = message;
    _lastError = message;
    _lastDetails = details.isEmpty ? [message] : details;
    _safeNotifyListeners();
  }

  String? _cleanExportName(String value, {bool notify = true}) {
    final name = _safeBaseName(value);
    if (name.isEmpty) {
      if (notify) _setError('Export name cannot be empty.');
      return null;
    }

    return name;
  }

  String _safeBaseName(String value) {
    final strippedExtension = p.basenameWithoutExtension(value.trim());
    final safe = strippedExtension.replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_').replaceAll(RegExp(r'\s+'), ' ').trim();
    return safe.replaceAll(RegExp(r'^\.+$'), '');
  }

  String _friendlyError(Object error) {
    return _friendlyErrorMessage(error);
  }

  String _extensionOf(String path) {
    final extension = p.extension(path);
    if (extension.isEmpty) return '';
    return extension.substring(1).toLowerCase();
  }

  String _normalizePath(String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return '';

    if (trimmed.startsWith('file://')) {
      return p.normalize(Uri.parse(trimmed).toFilePath());
    }

    return p.normalize(trimmed);
  }

  String _ensureZipExtension(String path) {
    if (path.isEmpty || p.extension(path).toLowerCase() == '.zip') {
      return path;
    }

    return '$path.zip';
  }

  String _pathKey(String path) {
    final absolute = p.normalize(p.absolute(path));
    if (Platform.isWindows || Platform.isMacOS) {
      return absolute.toLowerCase();
    }

    return absolute;
  }

  void _safeNotifyListeners() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

enum ExportMode {
  folder,
  originalFolders,
  zip,
}

class _ConversionResult {
  const _ConversionResult({
    required this.successes,
    required this.failures,
    required this.details,
  });

  final int successes;
  final int failures;
  final List<String> details;
}

class _FileConversionResult {
  const _FileConversionResult({
    required this.successes,
    required this.failures,
    required this.details,
  });

  final int successes;
  final int failures;
  final List<String> details;
}

class _PreparedFileConversion {
  const _PreparedFileConversion({
    required this.file,
    required this.exports,
    required this.initialResult,
  });

  final FileItem file;
  final List<_PlannedFileExport> exports;
  final _FileConversionResult initialResult;
}

class _PlannedFileExport {
  const _PlannedFileExport({
    required this.format,
    required this.outputPath,
  });

  final ImageFormat format;
  final String outputPath;
}

class _PreparedZipConversion {
  const _PreparedZipConversion({
    required this.file,
    required this.formats,
  });

  final FileItem file;
  final List<ImageFormat> formats;
}

class _ZipFileConversionResult {
  const _ZipFileConversionResult({
    required this.fileResult,
    required this.archiveFiles,
  });

  final _FileConversionResult fileResult;
  final List<_PendingArchiveFile> archiveFiles;
}

class _PendingArchiveFile {
  const _PendingArchiveFile({
    required this.candidateName,
    required this.bytes,
  });

  final String candidateName;
  final Uint8List bytes;
}

class _FileExportBatchIsolateRequest {
  const _FileExportBatchIsolateRequest({
    required this.inputPath,
    required this.fileName,
    required this.exports,
    required this.options,
  });

  final String inputPath;
  final String fileName;
  final List<_PlannedFileExport> exports;
  final ConvertOptions options;
}

class _ZipFileIsolateRequest {
  const _ZipFileIsolateRequest({
    required this.inputPath,
    required this.fileName,
    required this.outputBaseName,
    required this.formats,
    required this.options,
  });

  final String inputPath;
  final String fileName;
  final String outputBaseName;
  final List<ImageFormat> formats;
  final ConvertOptions options;
}

class _ZipWriteIsolateRequest {
  const _ZipWriteIsolateRequest({
    required this.zipPath,
    required this.archiveFiles,
  });

  final String zipPath;
  final List<_PendingArchiveFile> archiveFiles;
}

_FileConversionResult _convertFileExportsInIsolate(
  _FileExportBatchIsolateRequest request,
) {
  final converter = ImageConverter(defaultOptions: request.options);

  Uint8List inputBytes;
  try {
    inputBytes = Uint8List.fromList(File(request.inputPath).readAsBytesSync());
  } catch (error) {
    return _FileConversionResult(
      successes: 0,
      failures: request.exports.length,
      details: [
        for (final export in request.exports) '${request.fileName} -> ${export.format.extension}: ${_friendlyErrorMessage(error)}',
      ],
    );
  }

  var successes = 0;
  var failures = 0;
  final details = <String>[];

  for (final export in request.exports) {
    try {
      final outputBytes = converter.convert(
        inputBytes: inputBytes,
        outputFormat: export.format,
      );
      File(export.outputPath).writeAsBytesSync(outputBytes);
      successes++;
    } catch (error) {
      failures++;
      details.add(
        '${request.fileName} -> ${export.format.extension}: ${_friendlyErrorMessage(error)}',
      );
    }
  }

  return _FileConversionResult(
    successes: successes,
    failures: failures,
    details: details,
  );
}

_ZipFileConversionResult _convertZipFileInIsolate(
  _ZipFileIsolateRequest request,
) {
  final converter = ImageConverter(defaultOptions: request.options);
  var successes = 0;
  var failures = 0;
  final details = <String>[];
  final archiveFiles = <_PendingArchiveFile>[];

  Uint8List inputBytes;
  try {
    inputBytes = Uint8List.fromList(File(request.inputPath).readAsBytesSync());
  } catch (error) {
    for (final format in request.formats) {
      failures++;
      details.add(
        '${request.fileName} -> ${format.extension}: ${_friendlyErrorMessage(error)}',
      );
    }

    return _ZipFileConversionResult(
      fileResult: _FileConversionResult(
        successes: successes,
        failures: failures,
        details: details,
      ),
      archiveFiles: const [],
    );
  }

  for (final format in request.formats) {
    try {
      final outputBytes = converter.convert(
        inputBytes: inputBytes,
        outputFormat: format,
      );

      archiveFiles.add(
        _PendingArchiveFile(
          candidateName: '${request.outputBaseName}.${format.extension}',
          bytes: outputBytes,
        ),
      );
      successes++;
    } catch (error) {
      failures++;
      details.add(
        '${request.fileName} -> ${format.extension}: ${_friendlyErrorMessage(error)}',
      );
    }
  }

  return _ZipFileConversionResult(
    fileResult: _FileConversionResult(
      successes: successes,
      failures: failures,
      details: details,
    ),
    archiveFiles: archiveFiles,
  );
}

void _writeZipArchiveInIsolate(_ZipWriteIsolateRequest request) {
  final archive = Archive();
  for (final archiveFile in request.archiveFiles) {
    archive.addFile(
      ArchiveFile.bytes(archiveFile.candidateName, archiveFile.bytes),
    );
  }

  final encoded = ZipEncoder().encode(archive);
  File(request.zipPath).writeAsBytesSync(encoded, flush: true);
}

String _friendlyErrorMessage(Object error) {
  if (error is ImageConvertException) {
    return error.message;
  }

  if (error is FileSystemException) {
    return error.message;
  }

  if (error is ArgumentError) {
    return error.message?.toString() ?? error.toString();
  }

  return error.toString();
}
