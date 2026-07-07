class FileItem {
  const FileItem({
    required this.path,
    required this.fileName,
    required this.extension,
    required this.exportName,
    this.status = FileItemStatus.queued,
    this.message,
  });

  final String path;
  final String fileName;
  final String extension;
  final String exportName;
  final FileItemStatus status;
  final String? message;

  FileItem copyWith({
    String? path,
    String? fileName,
    String? extension,
    String? exportName,
    FileItemStatus? status,
    String? message,
  }) {
    return FileItem(
      path: path ?? this.path,
      fileName: fileName ?? this.fileName,
      extension: extension ?? this.extension,
      exportName: exportName ?? this.exportName,
      status: status ?? this.status,
      message: message,
    );
  }
}

enum FileItemStatus {
  queued,
  converting,
  converted,
  failed,
}
