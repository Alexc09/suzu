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

/// Android 12's "Media management" special app access: while it is on, moves to the trash and
/// back go through without Android's prompt.
enum MediaManagementAccess {
  /// Android 11 and older: there is no such access, so every move asks.
  notAvailable,

  /// The user has not turned it on: each move shows Android's prompt.
  off,

  /// Turned on: moves go through without a prompt.
  on,
}

/// Moves song files to Android's trash (kept 30 days, then deleted by Android) and back.
/// Android may show its own "Allow … to move to trash?" prompt, once per call, unless
/// "Media management" is on.
abstract interface class SongTrashService {
  Future<SongTrashOutcome> moveToTrash(List<int> mediaStoreIds);
  Future<SongTrashOutcome> restoreFromTrash(List<int> mediaStoreIds);

  /// Whether "Media management" is on now; read again when the user comes back to the app.
  Future<MediaManagementAccess> mediaManagementAccess();

  /// Opens Android's "Media management" page for this app (Android 12+). Throws a
  /// `PlatformException` when the phone has no settings page to open.
  Future<void> openMediaManagementSettings();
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

  @override
  Future<MediaManagementAccess> mediaManagementAccess() async =>
      switch (await _hostApi.getMediaManagementAccess()) {
        pg.MediaManagementAccess.notAvailable => MediaManagementAccess.notAvailable,
        pg.MediaManagementAccess.off => MediaManagementAccess.off,
        pg.MediaManagementAccess.on => MediaManagementAccess.on,
      };

  @override
  Future<void> openMediaManagementSettings() => _hostApi.openMediaManagementSettings();

  SongTrashOutcome _outcome(pg.SongTrashResult result) =>
      SongTrashOutcome(changedIds: result.changedIds, isSupported: result.isSupported);
}
