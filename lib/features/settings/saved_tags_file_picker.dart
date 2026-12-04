import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A file the user picked: a local [path] when Android gives one, otherwise its bytes.
typedef PickedTagsFile = ({
  String? path,
  Future<List<int>> Function() readBytes,
});

/// Opens Android's file picker for a saved-tags file. Tests swap in a fake.
abstract interface class SavedTagsFilePicker {
  /// Null when the user backs out without picking.
  Future<PickedTagsFile?> pick();
}

class SystemSavedTagsFilePicker implements SavedTagsFilePicker {
  const SystemSavedTagsFilePicker();

  @override
  Future<PickedTagsFile?> pick() async {
    // Any file type: Android often gives .json files a MIME type a JSON filter would grey out.
    // A wrong file gets a clear message from the importer instead.
    final file = await FilePicker.pickFile();
    if (file == null) return null;
    return (path: file.path, readBytes: file.readAsBytes);
  }
}

final savedTagsFilePickerProvider = Provider<SavedTagsFilePicker>(
  (ref) => const SystemSavedTagsFilePicker(),
);
