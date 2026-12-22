import 'bridge/bridge.g.dart' as pg;

/// A song whose file is cut off, because the app closed while it wrote it. The app still has the
/// old file. `path`: the file's full path, as in the library.
typedef BrokenSong = ({int mediaStoreId, String fileName, String path});

enum SongPutBackOutcome {
  putBack,

  /// The user said no to Android's question; the old file is kept.
  accessDenied,

  /// The file is gone or can't be written.
  failed,
}

/// `rescuedPath`, after [SongPutBackOutcome.failed]: where the old file is, such as
/// `Music/Rescued songs/Song.mp3`; null when the app keeps it and offers it again.
/// `otherFilePath`: where the file is now that lay in the song's place and was not the song; null
/// when there was none.
typedef SongPutBackResult = ({
  SongPutBackOutcome outcome,
  String? rescuedPath,
  String? otherFilePath,
});

/// Finds songs that a trim or a tag save left broken, and puts their old file back (Kotlin
/// `songwrite/`).
abstract interface class SongRescueService {
  Future<List<BrokenSong>> findBroken();

  /// [beforeWrite] runs once the user allowed it, right before the file changes.
  Future<SongPutBackResult> putBack(
    int mediaStoreId, {
    required Future<void> Function() beforeWrite,
  });
}

class PigeonSongRescueService implements SongRescueService {
  PigeonSongRescueService({pg.SongRescueHostApi? hostApi})
    : _hostApi = hostApi ?? pg.SongRescueHostApi() {
    pg.SongRescueEvents.setUp(_SongRescueEventsReceiver(() async => _beforeWrite?.call()));
  }

  final pg.SongRescueHostApi _hostApi;

  /// Of the song that is put back now.
  Future<void> Function()? _beforeWrite;

  @override
  Future<List<BrokenSong>> findBroken() async => [
    for (final song in await _hostApi.findBrokenSongs())
      (mediaStoreId: song.mediaStoreId, fileName: song.fileName, path: song.path),
  ];

  @override
  Future<SongPutBackResult> putBack(
    int mediaStoreId, {
    required Future<void> Function() beforeWrite,
  }) async {
    _beforeWrite = beforeWrite;
    final pg.SongPutBackResult result;
    try {
      result = await _hostApi.putSongBack(mediaStoreId);
    } finally {
      _beforeWrite = null;
    }
    return (
      outcome: switch (result.outcome) {
        pg.SongPutBackOutcome.putBack => SongPutBackOutcome.putBack,
        pg.SongPutBackOutcome.accessDenied => SongPutBackOutcome.accessDenied,
        pg.SongPutBackOutcome.failed => SongPutBackOutcome.failed,
      },
      rescuedPath: result.rescuedPath,
      otherFilePath: result.otherFilePath,
    );
  }
}

class _SongRescueEventsReceiver implements pg.SongRescueEvents {
  _SongRescueEventsReceiver(this._onBeforePutBack);

  final Future<void> Function() _onBeforePutBack;

  @override
  Future<void> onBeforePutBack() => _onBeforePutBack();
}
