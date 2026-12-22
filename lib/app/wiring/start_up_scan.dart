import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/library_scan/library_scan_view_model.dart';
import '../../features/player_bar/player_controller.dart';
import '../car/car_library_sync.dart';

/// Looks for new songs when the app opens. Joins the onboarding's scan when one still runs.
///
/// Android can give the files new ids while the app is closed. The queue from the last time could
/// not come back then: its songs are found again only by this scan. So the player asks for it once
/// more, after the playback service has the new ids.
class StartUpScan {
  StartUpScan(this._ref);

  final Ref _ref;
  final _ended = Completer<void>();

  /// Done when the scan has ended, also when it failed or music access is off. Never an error.
  Future<void> get ended => _ended.future;

  Future<void> call() async {
    try {
      await _ref.read(libraryScanProvider.notifier).scan();
    } finally {
      if (!_ended.isCompleted) _ended.complete();
    }
    if (!_ref.mounted) return;
    try {
      if (!_ref.read(playerControllerProvider.notifier).mayQueueStillComeBack) return;
      await _ref.read(carLibrarySyncProvider).sendNow();
      if (!_ref.mounted) return;
      await _ref.read(playerControllerProvider.notifier).restoreAfterScan();
    } on Object catch (error) {
      // The app only starts without the last queue.
      debugPrint('Could not look for the last queue again: $error');
    }
  }
}

final startUpScanProvider = Provider<StartUpScan>(StartUpScan.new);
