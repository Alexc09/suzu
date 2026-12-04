import 'package:flutter/foundation.dart';

import 'library_scan_service.dart';

/// Where the library scan stands. [songCount] is the library size as last known, shown in
/// every state (null until it has been read).
@immutable
sealed class LibraryScanState {
  const LibraryScanState({this.songCount});

  final int? songCount;
}

/// No scan running and none finished in this session.
class LibraryScanIdle extends LibraryScanState {
  const LibraryScanIdle({super.songCount});

  @override
  bool operator ==(Object other) =>
      other is LibraryScanIdle && other.songCount == songCount;

  @override
  int get hashCode => Object.hash(LibraryScanIdle, songCount);
}

class LibraryScanRunning extends LibraryScanState {
  const LibraryScanRunning({required this.phase, super.songCount});

  final LibraryScanPhase phase;

  @override
  bool operator ==(Object other) =>
      other is LibraryScanRunning &&
      other.phase == phase &&
      other.songCount == songCount;

  @override
  int get hashCode => Object.hash(LibraryScanRunning, phase, songCount);
}

class LibraryScanFinished extends LibraryScanState {
  LibraryScanFinished({required this.outcome, required this.finishedAt})
    : super(songCount: outcome.songCount);

  final LibraryScanOutcome outcome;
  final DateTime finishedAt;

  @override
  bool operator ==(Object other) =>
      other is LibraryScanFinished &&
      identical(other.outcome, outcome) &&
      other.finishedAt == finishedAt;

  @override
  int get hashCode => Object.hash(LibraryScanFinished, outcome, finishedAt);
}

/// Android turned music access off (usually after a system update); nothing can be scanned or
/// played until the user turns it back on.
class LibraryScanAccessLost extends LibraryScanState {
  const LibraryScanAccessLost({super.songCount});

  @override
  bool operator ==(Object other) =>
      other is LibraryScanAccessLost && other.songCount == songCount;

  @override
  int get hashCode => Object.hash(LibraryScanAccessLost, songCount);
}

/// The scan failed for another reason; [error] is kept for logs and tests, never shown raw.
class LibraryScanFailed extends LibraryScanState {
  const LibraryScanFailed({required this.error, super.songCount});

  final Object error;

  @override
  bool operator ==(Object other) =>
      other is LibraryScanFailed &&
      other.error == error &&
      other.songCount == songCount;

  @override
  int get hashCode => Object.hash(LibraryScanFailed, error, songCount);
}
