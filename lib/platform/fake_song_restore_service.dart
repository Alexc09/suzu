import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'fake_full_backup_service.dart';
import 'full_backup_service.dart' show FullBackupRunning;
import 'last_value_stream.dart';
import 'song_restore_service.dart';

/// A file that [FakeSongRestoreService.open] finds at an address; [kind] is null for a full backup.
typedef FakePickedBackup = ({
  PickedWithoutSongsKind? kind,
  Uint8List smallZip,
  SongRestoreCounts counts,
});

/// [SongRestoreService] for tests, with the limits of the real one: one job for backups and restores
/// together, the small zip is taken away from the caller, an end stays until [forgetEnd] or the next
/// start, an unfinished restore stays until [forgetUnfinished] or until a later restore brought all its
/// songs back, and the songs come in pieces of 500. A test moves the restore on with [step], [songsBack]
/// and [end]. For another run of the app give the same object to new classes.
class FakeSongRestoreService implements SongRestoreService {
  /// [cache] holds the small zips it gives out, [kept] those it took. With [backups], a full backup is
  /// refused while a restore runs, and the other way round.
  FakeSongRestoreService({required this.cache, required this.kept, this._backups}) {
    _backups?.isOtherJobRunning = () => _state is SongRestoreRunning;
  }

  static const int songsPerPiece = 500;

  final Directory cache;
  final Directory kept;
  final FakeFullBackupService? _backups;

  @override
  bool isAvailable = true;

  /// False as before Android 10.
  bool canRestore = true;

  /// The files that can be opened, by address.
  final Map<String, FakePickedBackup> files = {};

  /// The addresses that were opened and restored from, in order.
  final List<String> opened = [];
  final List<String> started = [];

  /// When set, the next call of that name throws it (and then clears it).
  final Map<String, SongRestoreException> nextFailures = {};

  /// Awaited at the start of every call, with its name: a future that never ends is an app that was
  /// closed there.
  Future<void> Function(String call)? onCall;

  int _lastId = 0;
  String? _takenZipPath;
  UnfinishedRestore? _unfinished;
  List<RestoredSong> _songs = const [];
  SongRestoreState? _state;
  final LastValueStream<SongRestoreState?> _states = LastValueStream(null);

  /// The address of [fileName] in the folder at [treeUri], for [files].
  static String addressOf(String treeUri, String fileName) => '$treeUri/document/$fileName';

  Future<void> _called(String call) async {
    await onCall?.call(call);
    if (nextFailures.remove(call) case final failure?) throw failure;
  }

  void _show(SongRestoreState? state) {
    _state = state;
    _states.add(state);
  }

  SongRestoreRunning get _running => switch (_state) {
    final SongRestoreRunning running => running,
    _ => throw StateError('No restore is running'),
  };

  @override
  Stream<SongRestoreState?> get states => _states.stream;

  @override
  Future<bool> canRestoreSongs() async => canRestore;

  @override
  Future<String?> addressInFolder(String treeUri, String fileName) async {
    await _called('addressInFolder');
    final address = addressOf(treeUri, fileName);
    return files.containsKey(address) ? address : null;
  }

  @override
  Future<PickedBackupContent> open(String address, SongRestoreLimits limits) async {
    await _called('open');
    opened.add(address);
    final file = files[address] ?? (throw const SongRestoreException('The file is gone'));
    if (file.kind case final kind?) return PickedWithoutSongs(kind);
    final path = '${cache.path}/small-${opened.length}.zip';
    File(path).writeAsBytesSync(file.smallZip);
    return PickedFullBackup(smallZipPath: path, counts: file.counts);
  }

  @override
  Future<bool> start({
    required String address,
    required String smallZipPath,
    required int songCount,
    required SongRestoreLimits limits,
  }) async {
    await _called('start');
    if (!canRestore) throw const SongRestoreException('This Android version adds no songs');
    if (_state is SongRestoreRunning || _backups?.stateNow is FullBackupRunning) return false;
    final smallZip = File(smallZipPath);
    if (!smallZip.existsSync()) throw const SongRestoreException('The small backup is not there');
    _takenZipPath = '${kept.path}/restore-${++_lastId}.zip';
    smallZip.renameSync(_takenZipPath!);
    started.add(address);
    _show(SongRestoreRunning(songCount: songCount, songsDone: 0, percent: 0));
    return true;
  }

  /// The running restore is this far.
  void step({required int songsDone, required int percent}) {
    final songCount = _running.songCount;
    if (songsDone > songCount || percent > 100) {
      throw ArgumentError('$songsDone songs and $percent % are more than there is');
    }
    _show(SongRestoreRunning(songCount: songCount, songsDone: songsDone, percent: percent));
  }

  /// Every song of the running restore is through, as [songs] say.
  void songsBack(List<RestoredSong> songs) {
    _running;
    _deleteUnfinished();
    _songs = List.unmodifiable(songs);
    final placed = songs.whereType<PlacedSong>();
    final added = placed.where((song) => song.isNew).length;
    _unfinished = UnfinishedRestore(
      id: 'restore-$_lastId',
      smallZipPath: _takenZipPath!,
      pieceCount: (songs.length / songsPerPiece).ceil(),
      added: added,
      hereAlready: placed.length - added,
      leftOut: songs.length - placed.length,
    );
    _show(SongRestoreSongsBack(addedSongs: added));
  }

  /// The running restore ends in another way: no playlists wait.
  void end(SongRestoreEnd end) {
    if (end is SongRestoreSongsBack) throw ArgumentError('Use songsBack');
    _running;
    File(_takenZipPath!).deleteSync();
    _show(end);
  }

  @override
  Future<void> stop() async {
    if (_state is SongRestoreRunning) end(const SongRestoreStopped(addedSongs: 0));
  }

  @override
  Future<void> forgetEnd() async {
    if (_state is SongRestoreEnd) _show(null);
  }

  @override
  Future<UnfinishedRestore?> unfinished() async {
    await _called('unfinished');
    return _unfinished;
  }

  @override
  Future<List<RestoredSong>> placedSongs(String id, int index) async {
    await _called('placedSongs');
    final unfinished = _unfinished;
    if (unfinished?.id != id || index < 0 || index >= unfinished!.pieceCount) {
      throw SongRestoreException('No piece $index of $id');
    }
    final start = index * songsPerPiece;
    return _songs.sublist(start, min(start + songsPerPiece, _songs.length));
  }

  @override
  Future<void> forgetUnfinished(String id) async {
    await _called('forgetUnfinished');
    if (_unfinished?.id == id) _deleteUnfinished();
  }

  void _deleteUnfinished() {
    if (_unfinished case final unfinished?) File(unfinished.smallZipPath).deleteSync();
    _unfinished = null;
    _songs = const [];
  }
}
