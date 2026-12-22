part of 'tuning.dart';

/// Looking for new songs (lib/app/wiring/rescan_on_resume.dart) and finding known ones again
/// (lib/data/repositories/library_sync_plan.dart).
class LibraryTuning {
  const LibraryTuning({this.rescanOnResumeMinGapSeconds = 30, this.sameSongToleranceSeconds = 2});

  factory LibraryTuning._read(_Reader r) {
    const d = LibraryTuning();
    return LibraryTuning(
      rescanOnResumeMinGapSeconds: r.integer(
        'rescanOnResumeMinGapSeconds',
        d.rescanOnResumeMinGapSeconds,
        min: 0,
        max: 86400,
      ),
      sameSongToleranceSeconds: r.number(
        'sameSongToleranceSeconds',
        d.sameSongToleranceSeconds,
        min: 0,
        max: 60,
      ),
    );
  }

  /// When the app comes back to the front it looks for new songs, unless the last scan finished
  /// less than this many seconds ago (so quick app switches don't scan again and again).
  final int rescanOnResumeMinGapSeconds;

  /// A scanned file of another size whose length differs from its song's by more than this many
  /// seconds is another song, saved under the same name.
  final double sameSongToleranceSeconds;
}
