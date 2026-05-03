import 'package:flutter/widgets.dart';
import 'package:guiconvert/pages/guiconvert/models/file_item.dart';

class MainViewModel extends ChangeNotifier {
  List<FileItem> _files = [];
  FileItem? _selectedFile;

  // Output Format Checks (matching image)
  bool _pngChecked = true;
  bool _jpgChecked = false;
  bool _bmpChecked = false;
  bool _jpegChecked = false;
  bool _gifChecked = true;

  // Filename Checks (matching image)
  bool _preserveOriginal = true;
  bool _saveToOriginalFolder = false;

  // Destination Options (matching image)
  bool _serveredFolder = true;
  String _destination = '';

  List<FileItem> get files => _files;
  FileItem? get selectedFile => _selectedFile;

  bool get pngChecked => _pngChecked;
  bool get jpgChecked => _jpgChecked;
  bool get bmpChecked => _bmpChecked;
  bool get jpegChecked => _jpegChecked;
  bool get gifChecked => _gifChecked;

  bool get preserveOriginal => _preserveOriginal;
  bool get saveToOriginalFolder => _saveToOriginalFolder;

  bool get serveredFolder => _serveredFolder;
  String get destination => _destination;

  void setFiles(List<FileItem> items) {
    _files = items;
    // Default select first item if present and none selected
    if (_files.isNotEmpty && _selectedFile == null) {
      _selectedFile = _files.first;
    }
    notifyListeners();
  }

  void selectFile(FileItem item) {
    _selectedFile = item;
    notifyListeners();
  }

  void clearAll() {
    _files = [];
    _selectedFile = null;
    notifyListeners();
  }

  void togglePng(bool? val) { _pngChecked = val ?? false; notifyListeners(); }
  void toggleJpg(bool? val) { _jpgChecked = val ?? false; notifyListeners(); }
  void toggleBmp(bool? val) { _bmpChecked = val ?? false; notifyListeners(); }
  void toggleJpeg(bool? val) { _jpegChecked = val ?? false; notifyListeners(); }
  void toggleGif(bool? val) { _gifChecked = val ?? false; notifyListeners(); }

  void togglePreserveOriginal(bool? val) { _preserveOriginal = val ?? false; notifyListeners(); }
  void toggleSaveToOriginalFolder(bool? val) { _saveToOriginalFolder = val ?? false; notifyListeners(); }

  void toggleServeredFolder(bool? val) { _serveredFolder = val ?? false; notifyListeners(); }

  void setDestination(String dst) { _destination = dst; notifyListeners(); }

  void reset() {
    _pngChecked = true;
    _jpgChecked = false;
    _bmpChecked = false;
    _jpegChecked = false;
    _gifChecked = true;
    _preserveOriginal = true;
    _saveToOriginalFolder = false;
    _serveredFolder = true;
    _destination = '';
    notifyListeners();
  }

  void browseDestination() {
    _destination = 'C:\\Windows\\Desktop\\ConvertedFiles';
    notifyListeners();
  }

  void convert() {
    _destination = 'Converting...';
    notifyListeners();
    Future.delayed(const Duration(seconds: 1), () {
      _destination = 'C:\\Windows\\Desktop\\ConvertedFiles';
      notifyListeners();
    });
  }
}
