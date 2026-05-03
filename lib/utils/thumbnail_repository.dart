import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Lightweight thumbnail repository for large image grids.
///
/// Features:
/// - LRU in-memory thumbnail cache
/// - Optional on-disk thumbnail cache
/// - Concurrency-limited thumbnail generation
class ThumbnailRepository {
  ThumbnailRepository({
    this.maxMemoryEntries = 300,
    this.maxConcurrentTasks = 3,
  });

  final int maxMemoryEntries;
  final int maxConcurrentTasks;

  final LinkedHashMap<String, Uint8List> _memoryCache = LinkedHashMap();
  final Map<String, Future<Uint8List>> _inFlight = {};
  final Queue<_ThumbnailTask> _queue = Queue();

  int _activeTasks = 0;
  Directory? _cacheDir;

  Future<Uint8List> getThumbnail({
    required String filePath,
    required int targetWidth,
    required int targetHeight,
  }) async {
    final normalizedPath = _normalizeFilePath(filePath);
    final file = File(normalizedPath);
    final stat = await file.stat();

    final safeWidth = targetWidth.clamp(32, 1024);
    final safeHeight = targetHeight.clamp(32, 1024);
    final cacheKey = _buildCacheKey(
      normalizedPath,
      safeWidth,
      safeHeight,
      stat.modified.millisecondsSinceEpoch,
    );

    final fromMemory = _getFromMemory(cacheKey);
    if (fromMemory != null) {
      return fromMemory;
    }

    final existing = _inFlight[cacheKey];
    if (existing != null) {
      return existing;
    }

    final completer = Completer<Uint8List>();
    _inFlight[cacheKey] = completer.future;
    _queue.add(
      _ThumbnailTask(
        key: cacheKey,
        filePath: normalizedPath,
        targetWidth: safeWidth,
        targetHeight: safeHeight,
        completer: completer,
      ),
    );

    _drainQueue();
    return completer.future;
  }

  String _normalizeFilePath(String path) {
    if (path.startsWith('file://')) {
      return Uri.parse(path).toFilePath();
    }
    return path;
  }

  Future<void> clearCaches() async {
    _memoryCache.clear();
    _inFlight.clear();
    _queue.clear();

    final dir = await _ensureCacheDir();
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
    _cacheDir = null;
  }

  void dispose() {
    _memoryCache.clear();
    _inFlight.clear();
    _queue.clear();
  }

  void _drainQueue() {
    while (_activeTasks < maxConcurrentTasks && _queue.isNotEmpty) {
      final task = _queue.removeFirst();
      _activeTasks++;

      _executeTask(task).whenComplete(() {
        _activeTasks--;
        _inFlight.remove(task.key);
        _drainQueue();
      });
    }
  }

  Future<void> _executeTask(_ThumbnailTask task) async {
    try {
      final cacheFile = await _cacheFileForKey(task.key);
      if (await cacheFile.exists()) {
        final bytes = await cacheFile.readAsBytes();
        _putInMemory(task.key, bytes);
        task.completer.complete(bytes);
        return;
      }

      final bytes = await Isolate.run(
        () => _generateThumbnailBytes(
          filePath: task.filePath,
          targetWidth: task.targetWidth,
          targetHeight: task.targetHeight,
        ),
      );

      await cacheFile.writeAsBytes(bytes, flush: false);
      _putInMemory(task.key, bytes);
      task.completer.complete(bytes);
    } catch (error, stackTrace) {
      // Safe fallback: return original bytes so UI can still render image.
      try {
        final raw = await File(task.filePath).readAsBytes();
        task.completer.complete(raw);
      } catch (_) {
        task.completer.completeError(error, stackTrace);
      }
    }
  }

  Uint8List? _getFromMemory(String key) {
    final value = _memoryCache.remove(key);
    if (value != null) {
      // Touch key for LRU order.
      _memoryCache[key] = value;
    }
    return value;
  }

  void _putInMemory(String key, Uint8List bytes) {
    _memoryCache.remove(key);
    _memoryCache[key] = bytes;

    while (_memoryCache.length > maxMemoryEntries) {
      _memoryCache.remove(_memoryCache.keys.first);
    }
  }

  Future<File> _cacheFileForKey(String key) async {
    final dir = await _ensureCacheDir();
    return File('${dir.path}/$key.png');
  }

  Future<Directory> _ensureCacheDir() async {
    if (_cacheDir != null) {
      return _cacheDir!;
    }

    final dir = Directory('${Directory.systemTemp.path}/guiconvert_thumb_cache');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    _cacheDir = dir;
    return dir;
  }

  String _buildCacheKey(
    String filePath,
    int targetWidth,
    int targetHeight,
    int modifiedMillis,
  ) {
    final raw = '$filePath|$targetWidth|$targetHeight|$modifiedMillis';
    return _fnv1a64Hex(raw);
  }

  String _fnv1a64Hex(String input) {
    const int offsetBasis = 0xcbf29ce484222325;
    const int prime = 0x100000001b3;
    var hash = offsetBasis;

    for (final codeUnit in input.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * prime) & 0xFFFFFFFFFFFFFFFF;
    }

    return hash.toRadixString(16).padLeft(16, '0');
  }
}

class _ThumbnailTask {
  const _ThumbnailTask({
    required this.key,
    required this.filePath,
    required this.targetWidth,
    required this.targetHeight,
    required this.completer,
  });

  final String key;
  final String filePath;
  final int targetWidth;
  final int targetHeight;
  final Completer<Uint8List> completer;
}

Uint8List _generateThumbnailBytes({
  required String filePath,
  required int targetWidth,
  required int targetHeight,
}) {
  final sourceBytes = File(filePath).readAsBytesSync();
  final decoded = img.decodeImage(sourceBytes);
  if (decoded == null) {
    // Fallback: let Flutter render the original bytes when decode fails here.
    return sourceBytes;
  }

  final thumbnail = img.copyResize(
    decoded,
    width: targetWidth,
    height: targetHeight,
    maintainAspect: true,
    interpolation: img.Interpolation.average,
  );

  return Uint8List.fromList(img.encodePng(thumbnail, level: 6));
}
