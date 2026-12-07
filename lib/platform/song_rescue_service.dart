import 'bridge/bridge.g.dart' as pg;

/// A song whose file is cut off, because the app closed while it wrote it. The app still has the
/// old file.
typedef BrokenSong = ({int mediaStoreId, String fileName});

enum SongPutBackOutcome {
  putBack,

  /// The user said no to Android's question; the old file is kept.
  accessDenied,

  /// The file is gone or can't be written.
  failed,
}

/// `rescuedPath`, after [SongPutBackOutcome.failed]: where the old file is, such as
/// `Music/Rescued songs/Song.mp3`; null when the app keeps it and offers it again.
typedef SongPutBackResult = ({SongPutBackOutcome outcome, String? rescuedPath});

/// Finds songs that a trim or a tag save left broken, and puts their old file back (Kotlin
/// `songwrite/`).
abstract interface class SongRescueService {
  Future<List<BrokenSong>> findBroken();

  Future<SongPutBackResult> putBack(int mediaStoreId);
}

class PigeonSongRescueService implements SongRescueService {
  PigeonSongRescueService({pg.SongRescueHostApi? hostApi})
    : _hostApi = hostApi ?? pg.SongRescueHostApi();

  final pg.SongRescueHostApi _hostApi;

  @override
  Future<List<BrokenSong>> findBroken() async => [
    for (final song in await _hostApi.findBrokenSongs())
      (mediaStoreId: song.mediaStoreId, fileName: song.fileName),
  ];

  @override
  Future<SongPutBackResult> putBack(int mediaStoreId) async {
    final result = await _hostApi.putSongBack(mediaStoreId);
    return (
      outcome: switch (result.outcome) {
        pg.SongPutBackOutcome.putBack => SongPutBackOutcome.putBack,
        pg.SongPutBackOutcome.accessDenied => SongPutBackOutcome.accessDenied,
        pg.SongPutBackOutcome.failed => SongPutBackOutcome.failed,
      },
      rescuedPath: result.rescuedPath,
    );
  }
}
