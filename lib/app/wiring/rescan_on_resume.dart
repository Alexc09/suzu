import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../data/providers.dart' hide clockProvider;
import '../../features/library_scan/library_scan_state.dart';
import '../../features/library_scan/library_scan_view_model.dart';

/// Looks for new songs each time the app comes back to the front (user decision, 2026-12-06),
/// through the same scan as the app start and Settings › Rescan library. No pop-up: the scan
/// shows only where scans already show. Read once by the main shell.
final rescanOnResumeProvider = Provider<void>((ref) {
  void rescanIfDue() {
    final minGap = Duration(seconds: ref.read(tuningProvider).library.rescanOnResumeMinGapSeconds);
    final isDue = shouldRescanOnResume(
      ref.read(libraryScanProvider),
      now: ref.read(clockProvider).now(),
      minGap: minGap,
    );
    if (isDue) unawaited(ref.read(libraryScanProvider.notifier).scan());
  }

  final lifecycle = AppLifecycleListener(onResume: rescanIfDue);
  ref.onDispose(lifecycle.dispose);
});

/// False while a scan runs, or when the last one finished less than [minGap] before [now] (a
/// quick app switch); true otherwise, also after a failed scan or when music access was off.
bool shouldRescanOnResume(
  LibraryScanState state, {
  required DateTime now,
  required Duration minGap,
}) => switch (state) {
  LibraryScanRunning() => false,
  LibraryScanFinished(:final finishedAt) => now.difference(finishedAt) >= minGap,
  _ => true,
};
