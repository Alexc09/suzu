import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/files/read_at_most.dart';
import '../../../data/providers.dart';

/// A playlist file the user picked: its name as Android shows it, and a way to read it.
typedef PickedPlaylistFile = ({String name, Future<List<int>> Function() readBytes});

/// Opens Android's file picker for an .m3u or .m3u8 file. Tests swap in a fake.
abstract interface class PlaylistFilePicker {
  /// Null when the user backs out without picking.
  Future<PickedPlaylistFile?> pick();
}

class SystemPlaylistFilePicker implements PlaylistFilePicker {
  const SystemPlaylistFilePicker({required this.maxBytes});

  /// A bigger file counts as one that can't be read.
  final int maxBytes;

  @override
  Future<PickedPlaylistFile?> pick() async {
    // Android's picker still lists other files, but greyed out and not tappable. It filters by
    // file type: audio/x-mpegurl is what Android gives both endings (seen on Android 16).
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['m3u8', 'm3u'],
    );
    if (file == null) return null;
    return (
      name: file.name,
      readBytes: () async =>
          await readAtMost(
            maxBytes: maxBytes,
            length: await file.length(),
            openRead: file.readAsByteStream,
          ) ??
          (throw const FormatException('Too big for a playlist')),
    );
  }
}

final playlistFilePickerProvider = Provider<PlaylistFilePicker>(
  (ref) =>
      SystemPlaylistFilePicker(maxBytes: ref.watch(tuningProvider).playlistImport.maxFileBytes),
);
