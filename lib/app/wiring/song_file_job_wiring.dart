import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../../core/song_file/song_file_seam.dart';
import '../../platform/providers.dart';
import '../../platform/song_file_service.dart';

/// The save that runs, for the line in EQ & FX. It asks each time the sheet opens, so a save from
/// before the app was opened again shows too.
class _RunningSongFile extends Notifier<SongFileJob?> {
  @override
  SongFileJob? build() {
    if (!ref.watch(isSongFileServiceReadyProvider)) return null;
    final files = ref.watch(songFileServiceProvider);
    var heardStatus = false;
    final statuses = files.statuses.listen(
      (status) {
        heardStatus = true;
        state = _jobOf(status);
      },
      onError: (Object error, StackTrace stack) =>
          debugPrint('Song file status failed: $error\n$stack'),
    );
    ref.onDispose(statuses.cancel);
    unawaited(_ask(files, isOutdated: () => heardStatus));
    return null;
  }

  Future<void> _ask(SongFileService files, {required bool Function() isOutdated}) async {
    try {
      final status = await files.status();
      if (ref.mounted && !isOutdated()) state = _jobOf(status);
    } catch (error, stack) {
      debugPrint('Song file status could not be read: $error\n$stack');
    }
  }

  static SongFileJob? _jobOf(SongFileStatus? status) => status == null || !status.isRunning
      ? null
      : SongFileJob(fileName: status.fileName, percent: status.percent);
}

final _runningSongFileProvider = NotifierProvider.autoDispose<_RunningSongFile, SongFileJob?>(
  _RunningSongFile.new,
);

List<Override> songFileJobOverrides() => [
  songFileJobProvider.overrideWith((ref) => ref.watch(_runningSongFileProvider)),
  cancelSongFileProvider.overrideWith(
    (ref) => () async {
      try {
        await ref.read(songFileServiceProvider).cancel();
      } catch (error, stack) {
        debugPrint('Song file could not be cancelled: $error\n$stack');
      }
    },
  ),
];
