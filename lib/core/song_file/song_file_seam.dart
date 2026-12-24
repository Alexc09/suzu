import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens "Save as a song file" for one song of the library.
typedef OpenSongFile = void Function(BuildContext context, int songId);

/// Features can't import `lib/app`, so the app fills this in (`lib/app/wiring/song_file_wiring.dart`).
/// Null hides every way in.
final openSongFileProvider = Provider<OpenSongFile?>((ref) => null);

/// Looks for new songs after a save, so that the new file is in the library. The app fills it in.
final findSavedSongFileProvider = Provider<Future<void> Function()?>((ref) => null);

/// The song that "Save as a song file" in EQ & FX is for; null while no song of the library plays.
/// The app fills it in.
final songFileRowSongProvider = Provider.autoDispose<int?>((ref) => null);

/// A save that runs, for the line in EQ & FX.
@immutable
class SongFileJob {
  const SongFileJob({required this.fileName, required this.percent});

  final String fileName;

  /// Null while the song does not say how long it is.
  final int? percent;

  @override
  bool operator ==(Object other) =>
      other is SongFileJob && other.fileName == fileName && other.percent == percent;

  @override
  int get hashCode => Object.hash(fileName, percent);
}

/// The save that runs, of any song; null when none does. The app fills it in
/// (`lib/app/wiring/song_file_job_wiring.dart`).
final songFileJobProvider = Provider.autoDispose<SongFileJob?>((ref) => null);

/// Stops the save that runs. The app fills it in, and says that it was stopped.
final cancelSongFileProvider = Provider<Future<void> Function()>((ref) => () async {});
