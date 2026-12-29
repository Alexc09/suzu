import 'dart:io';
import 'dart:typed_data';

import 'full_backup_service.dart';
import 'last_value_stream.dart';
import 'models/export_folder.dart';

/// [FullBackupService] for tests, with the limits of the real one: one backup at a time, the small zip
/// is taken away from the caller, and an end stays until [forgetEnd] or the next start. A test
/// moves the backup on with [step] and [end].
class FakeFullBackupService implements FullBackupService {
  FakeFullBackupService({this.isAvailable = true, FullBackupState? state})
    : _state = state,
      _states = LastValueStream(state);

  @override
  bool isAvailable;

  /// The backups that ran, with the small zip each one took.
  final List<({FullBackupRequest request, Uint8List smallZip})> started = [];

  /// When set, the next [start] throws it (and then clears it); the small zip stays with the caller.
  FullBackupException? nextStartFailure;

  /// The next backup looks at the room first: no progress until [step].
  bool isPreparingFirst = false;

  /// Whether songs are being restored: that and a backup are one job (`FakeSongRestoreService` sets it).
  bool Function()? isOtherJobRunning;

  /// What [states] says now.
  FullBackupState? get stateNow => _state;

  FullBackupState? _state;
  final LastValueStream<FullBackupState?> _states;

  @override
  Stream<FullBackupState?> get states => _states.stream;

  void _show(FullBackupState? state) {
    _state = state;
    _states.add(state);
  }

  FullBackupRunning get _running => switch (_state) {
    final FullBackupRunning running => running,
    _ => throw StateError('No full backup is running'),
  };

  // Not async file work: that never ends under a widget test's fake clock.
  @override
  Future<bool> start(FullBackupRequest request) async {
    if (_state is FullBackupRunning || (isOtherJobRunning?.call() ?? false)) return false;
    if (nextStartFailure case final failure?) {
      nextStartFailure = null;
      throw failure;
    }
    if (!request.treeUri.contains('/tree/')) {
      throw const FullBackupException('This is no picked folder');
    }
    final smallZip = File(request.smallZipPath);
    if (!smallZip.existsSync()) throw const FullBackupException('The small backup is not there');
    started.add((request: request, smallZip: smallZip.readAsBytesSync()));
    smallZip.deleteSync();
    _show(
      FullBackupRunning(
        folder: ExportFolder(treeUri: request.treeUri, label: request.treeUri),
        songCount: request.songs.length,
        songsDone: 0,
        percent: 0,
        isPreparing: isPreparingFirst,
      ),
    );
    return true;
  }

  /// The running backup is this far.
  void step({required int songsDone, required int percent}) {
    final running = _running;
    if (songsDone > running.songCount || percent > 100) {
      throw ArgumentError('$songsDone songs and $percent % are more than there is');
    }
    _show(
      FullBackupRunning(
        folder: running.folder,
        songCount: running.songCount,
        songsDone: songsDone,
        percent: percent,
      ),
    );
  }

  /// The running backup ends as [endIn] makes it from the picked folder.
  void end(FullBackupEnd Function(ExportFolder? folder) endIn) => _show(endIn(_running.folder));

  /// An earlier backup was cut off, as Android's side finds out a moment after the app's start.
  void tellCutOff({String? fileName}) {
    if (_state is FullBackupRunning) throw StateError('A full backup is running');
    _show(FullBackupCutOff(folder: null, fileName: fileName));
  }

  @override
  Future<void> stop() async {
    if (_state is FullBackupRunning) end((folder) => FullBackupStopped(folder: folder));
  }

  @override
  Future<void> forgetEnd() async {
    if (_state is FullBackupEnd) _show(null);
  }
}
