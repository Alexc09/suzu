import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../platform/file_picker_service.dart';
import '../../platform/providers.dart';

/// A file the user picked, and a way to read it.
typedef PickedTagsFile = ({Future<Uint8List> Function() readBytes});

/// Opens Android's file picker for a saved-tags file. Tests swap in a fake.
abstract interface class SavedTagsFilePicker {
  /// Null when the user backs out without picking.
  Future<PickedTagsFile?> pick();
}

class SystemSavedTagsFilePicker implements SavedTagsFilePicker {
  const SystemSavedTagsFilePicker(this._files, {required this.maxBytes});

  final FilePickerService _files;

  /// A bigger file counts as one that can't be read.
  final int maxBytes;

  @override
  Future<PickedTagsFile?> pick() async {
    // Any file type: Android often gives .json files a MIME type a JSON filter would grey out.
    // A wrong file gets a clear message from the importer instead.
    final file = await _files.pick();
    if (file == null) return null;
    return (readBytes: () => file.read(maxBytes: maxBytes));
  }
}

final savedTagsFilePickerProvider = Provider<SavedTagsFilePicker>(
  (ref) => SystemSavedTagsFilePicker(
    ref.watch(filePickerServiceProvider),
    maxBytes: ref.watch(tuningProvider).savedTagsImport.maxFileBytes,
  ),
);
