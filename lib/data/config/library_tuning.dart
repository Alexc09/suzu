part of 'tuning.dart';

/// Looking for new songs (lib/app/wiring/rescan_on_resume.dart).
class LibraryTuning {
  const LibraryTuning({this.rescanOnResumeMinGapSeconds = 30});

  factory LibraryTuning._read(_Reader r) {
    const d = LibraryTuning();
    return LibraryTuning(
      rescanOnResumeMinGapSeconds: r.integer(
        'rescanOnResumeMinGapSeconds',
        d.rescanOnResumeMinGapSeconds,
        min: 0,
        max: 86400,
      ),
    );
  }

  /// When the app comes back to the front it looks for new songs, unless the last scan finished
  /// less than this many seconds ago (so quick app switches don't scan again and again).
  final int rescanOnResumeMinGapSeconds;
}
