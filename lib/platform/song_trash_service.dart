import 'bridge/bridge.g.dart' as pg;

/// What happened to a move to the trash or back.
class SongTrashOutcome {
  const SongTrashOutcome({required this.changedIds, this.isSupported = true});

  /// The media store ids now in the asked state, in the order given. Songs the user did not
  /// allow, or whose files are gone, are left out.
  final List<int> changedIds;

  /// False before Android 11, which has no trash: nothing changed.
  final bool isSupported;
}

/// Moves song files to Android's trash (kept 30 days, then deleted by Android) and back.
/// Android may show its own "Allow … to move to trash?" prompt, once per call.
abstract interface class SongTrashService {
  Future<SongTrashOutcome> moveToTrash(List<int> mediaStoreIds);
  Future<SongTrashOutcome> restoreFromTrash(List<int> mediaStoreIds);
}

/// [SongTrashService] on the Kotlin media store code (`trash/`).
class PigeonSongTrashService implements SongTrashService {
  PigeonSongTrashService({pg.SongTrashHostApi? hostApi})
    : _hostApi = hostApi ?? pg.SongTrashHostApi();

  final pg.SongTrashHostApi _hostApi;

  @override
  Future<SongTrashOutcome> moveToTrash(List<int> mediaStoreIds) async =>
      _outcome(await _hostApi.moveToTrash(mediaStoreIds));

  @override
  Future<SongTrashOutcome> restoreFromTrash(List<int> mediaStoreIds) async =>
      _outcome(await _hostApi.restoreFromTrash(mediaStoreIds));

  SongTrashOutcome _outcome(pg.SongTrashResult result) =>
      SongTrashOutcome(changedIds: result.changedIds, isSupported: result.isSupported);
}
