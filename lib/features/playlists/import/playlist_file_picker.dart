import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A playlist file the user picked: its name as Android shows it, and a way to read it.
typedef PickedPlaylistFile = ({String name, Future<List<int>> Function() readBytes});

/// Opens Android's file picker for an .m3u or .m3u8 file. Tests swap in a fake.
abstract interface class PlaylistFilePicker {
  /// Null when the user backs out without picking.
  Future<PickedPlaylistFile?> pick();
}

class SystemPlaylistFilePicker implements PlaylistFilePicker {
  const SystemPlaylistFilePicker();

  @override
  Future<PickedPlaylistFile?> pick() async {
    // Any file type: Android gives .m3u and .m3u8 files several MIME types (or none), and an
    // extension filter greys some of them out. A wrong file gets "Couldn't read" instead.
    final file = await FilePicker.pickFile();
    if (file == null) return null;
    return (name: file.name, readBytes: file.readAsBytes);
  }
}

final playlistFilePickerProvider = Provider<PlaylistFilePicker>(
  (ref) => const SystemPlaylistFilePicker(),
);
