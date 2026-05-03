import 'package:bloc/bloc.dart';
import 'package:cross_file/cross_file.dart';
import 'package:equatable/equatable.dart';

class DropManagerState extends Equatable {
  /// The list of files that have been dropped.
  final Iterable<XFile> files;

  const DropManagerState._({
    required this.files,
  });

  const DropManagerState.initial()
    : this._(
        files: const [],
      );

  DropManagerState copyWith({
    Iterable<XFile>? files,
  }) {
    return DropManagerState._(
      files: files ?? this.files,
    );
  }

  @override
  List<Object?> get props => [
    files,
  ];
}

class DropManager extends Cubit<DropManagerState> {
  DropManager() : super(DropManagerState.initial());

  /// Adds the given [files] to the current list of files in the state.
  void addFiles(List<XFile> files) {
    emit(
      state.copyWith(
        files: [...state.files, ...files],
      ),
    );
  }

  void removeFiles(List<XFile> files) {
    emit(
      state.copyWith(
        files: [...state.files].where((f) => !files.contains(f)),
      ),
    );
  }

  /// Clears the list of files in the state.
  void clearFiles() {
    emit(
      state.copyWith(
        files: [],
      ),
    );
  }
}
