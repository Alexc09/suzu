import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/rescan_on_resume.dart';
import 'package:music_player/core/clock.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/providers.dart' hide clockProvider;
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/features/library_scan/library_scan_service.dart';
import 'package:music_player/features/library_scan/library_scan_state.dart';
import 'package:music_player/features/library_scan/library_scan_view_model.dart';

/// The app-wide scan, counting scans instead of running them.
class _CountingScan extends LibraryScanViewModel {
  _CountingScan(this._first);

  final LibraryScanState _first;
  int scanCount = 0;

  @override
  LibraryScanState build() => _first;

  @override
  Future<void> scan() async => scanCount++;
}

final _noon = DateTime(2026, 12, 6, 12);

LibraryScanFinished _finishedAt(DateTime time) => LibraryScanFinished(
  outcome: const LibraryScanOutcome(
    report: LibrarySyncReport(addedCount: 0, updatedCount: 0, unchangedCount: 3, missingCount: 0),
    songCount: 3,
  ),
  finishedAt: time,
);

void main() {
  group('shouldRescanOnResume', () {
    const gap = Duration(seconds: 30);

    test('scans when no scan ran yet, or the last one failed or lost music access', () {
      for (final state in <LibraryScanState>[
        const LibraryScanIdle(),
        LibraryScanFailed(error: StateError('disk'), songCount: 3),
        const LibraryScanAccessLost(songCount: 3),
      ]) {
        expect(
          shouldRescanOnResume(state, now: _noon, minGap: gap),
          isTrue,
          reason: '$state',
        );
      }
    });

    test('skips while a scan runs', () {
      const running = LibraryScanRunning(phase: LibraryScanPhase.findingSongs);
      expect(shouldRescanOnResume(running, now: _noon, minGap: gap), isFalse);
    });

    test('skips a quick app switch, scans once the gap has passed', () {
      final finished = _finishedAt(_noon);
      final soon = _noon.add(const Duration(seconds: 29));
      final later = _noon.add(gap);
      expect(shouldRescanOnResume(finished, now: soon, minGap: gap), isFalse);
      expect(shouldRescanOnResume(finished, now: later, minGap: gap), isTrue);
    });
  });

  group('coming back to the front', () {
    Future<_CountingScan> resumeOnce(
      WidgetTester tester,
      LibraryScanState state, {
      required int minGapSeconds,
      required DateTime now,
    }) async {
      final scan = _CountingScan(state);
      final container = ProviderContainer(
        overrides: [
          libraryScanProvider.overrideWith(() => scan),
          clockProvider.overrideWithValue(FixedClock(now)),
          tuningProvider.overrideWithValue(
            Tuning(library: LibraryTuning(rescanOnResumeMinGapSeconds: minGapSeconds)),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(rescanOnResumeProvider);
      container.read(libraryScanProvider);
      // Away to another app and back, through the states Android reports in order.
      for (final lifecycleState in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(lifecycleState);
      }
      await tester.pump();
      return scan;
    }

    testWidgets('looks for new songs when the app comes back', (tester) async {
      final scan = await resumeOnce(
        tester,
        _finishedAt(_noon),
        minGapSeconds: 30,
        now: _noon.add(const Duration(minutes: 5)),
      );
      expect(scan.scanCount, 1);
    });

    testWidgets('a quick switch soon after a scan does not scan again', (tester) async {
      final scan = await resumeOnce(
        tester,
        _finishedAt(_noon),
        minGapSeconds: 30,
        now: _noon.add(const Duration(seconds: 10)),
      );
      expect(scan.scanCount, 0);
    });
  });
}
