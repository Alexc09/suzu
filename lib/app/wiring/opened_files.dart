import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../features/player_bar/player_bar.dart';
import '../../platform/models.dart';
import '../../platform/player_service.dart';
import '../../platform/providers.dart';
import 'app_navigation.dart';

/// Another app's "Open with" asks for a file with this and its id (Kotlin
/// extras/OpenRequests.fileOf).
const String openFileRequestPrefix = 'file:';

/// The id of the file that [request] asks to play; null for any other request.
int? openedFileIdOf(String? request) {
  if (request == null || !request.startsWith(openFileRequestPrefix)) return null;
  final id = int.tryParse(request.substring(openFileRequestPrefix.length));
  return id != null && isOpenedFile(id) ? id : null;
}

/// An opened file as a song row, so the player's screens show it like any song. It is never saved.
/// Its id stands in for the MediaStore id too: the cover is asked for with it.
Song songOfOpenedFile(OpenedFile file) => Song(
  id: file.songId,
  mediaStoreId: file.songId,
  path: '',
  relativePath: '',
  fileName: file.fileName,
  title: file.shownTitle,
  artist: file.artist,
  album: file.album,
  albumArtist: '',
  albumId: 0,
  durationMs: file.durationMs,
  sizeBytes: file.sizeBytes,
  mimeType: '',
  dateAddedSec: 0,
  dateModifiedSec: 0,
  isMissing: false,
);

/// What was read from the opened files, kept so each is read once.
class OpenedFileFacts {
  OpenedFileFacts(this._player);

  final PlayerService _player;
  final Map<int, OpenedFile> _read = {};

  /// Null when the playback service no longer knows the file.
  Future<OpenedFile?> of(int id) async {
    final file = _read[id] ?? await _player.readOpenedFile(id);
    if (file != null) _read[id] = file;
    return file;
  }

  /// The row of a file in the queue, also after the app's screen was closed and opened again.
  Future<Song?> songOf(int id) async {
    final file = await of(id);
    return file == null ? null : songOfOpenedFile(file);
  }
}

final openedFileFactsProvider = Provider<OpenedFileFacts>(
  (ref) => OpenedFileFacts(ref.watch(playerServiceProvider)),
);

/// Plays files that other apps open with this one.
class OpenedFiles {
  OpenedFiles(this._ref);

  final Ref _ref;
  int _latest = 0;

  /// Plays file [id]: as the library song it is, when it is one. True when it was given to the
  /// player. False when it can't be opened (the user is told), or another file was opened since.
  Future<bool> play(int id) async {
    final latest = ++_latest;
    OpenedFile? file;
    try {
      file = await _ref.read(openedFileFactsProvider).of(id);
      if (latest != _latest || file == null) return false;
      if (!file.canOpen) {
        _tellCannotOpen(file);
        return false;
      }
      final song = await _ref.read(libraryRepositoryProvider).presentSongOfFile(file);
      if (latest != _latest) return false;
      await _ref
          .read(playerControllerProvider.notifier)
          .playSongs(
            [song?.id ?? id],
            listName: appL10nOf(_key).openedFileListName,
            openedFileId: id,
          );
      return true;
    } on Object catch (error) {
      debugPrint('Could not play an opened file: $error');
      if (latest == _latest) _tellCannotOpen(file);
      return false;
    }
  }

  void _tellCannotOpen(OpenedFile? file) {
    if (_key.currentContext == null) return;
    final l10n = appL10nOf(_key);
    final name = file?.shownTitle ?? '';
    showRootSnackBar(
      _key,
      message: name.isEmpty ? l10n.openedFileFailedNoName : l10n.openedFileFailed(name),
    );
  }

  GlobalKey<NavigatorState> get _key => _ref.read(rootNavigatorKeyProvider);
}

final openedFilesProvider = Provider<OpenedFiles>(OpenedFiles.new);
