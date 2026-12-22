import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/format/mix_reason.dart';
import '../../data/config/tuning.dart';
import '../../data/providers.dart' hide clockProvider;
import '../../features/home/home_state.dart';
import '../../features/home/home_view_model.dart';
import '../../features/library_scan/library_scan_state.dart';
import '../../features/library_scan/library_scan_view_model.dart';

/// Looks for new songs each time the app comes back to the front (user decision, 2026-12-06),
/// through the same scan as the app start and Settings › Rescan library. No pop-up: the scan
/// shows only where scans already show. Home loads again when [isHomeOutOfDate]: a scan that finds
/// nothing new changes nothing on it. Read once by the main shell.
final rescanOnResumeProvider = Provider<void>((ref) {
  // Weak: Home is not loaded for this alone.
  HomeState? shownHome;
  ref.listen(homeViewModelProvider, weak: true, (_, home) => shownHome = home.value);

  void rescanIfDue() {
    final now = ref.read(clockProvider).now();
    final minGap = Duration(seconds: ref.read(tuningProvider).library.rescanOnResumeMinGapSeconds);
    final isDue = shouldRescanOnResume(ref.read(libraryScanProvider), now: now, minGap: minGap);
    if (isDue) unawaited(ref.read(libraryScanProvider.notifier).scan());
    final home = shownHome;
    if (home != null && isHomeOutOfDate(home, now: now, mixes: ref.read(tuningProvider).mixes)) {
      ref.invalidate(homeViewModelProvider);
    }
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

/// Whether [home] may show something else now: it says "Music access was turned off", which Android's
/// settings may have changed, or it was loaded on another day or in another part of the day (the
/// late night too, which has its own mixes).
bool isHomeOutOfDate(HomeState home, {required DateTime now, required MixTuning mixes}) {
  if (!home.hasMusicAccess) return true;
  final loadedAt = home.loadedAt;
  return loadedAt != null &&
      (!DateUtils.isSameDay(loadedAt, now) ||
          partOfDayAt(loadedAt.hour) != partOfDayAt(now.hour) ||
          mixes.isLateNight(loadedAt.hour) != mixes.isLateNight(now.hour));
}
