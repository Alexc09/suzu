import 'dart:async';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/settings/delete_without_asking_store.dart';
import '../../../platform/providers.dart';
import '../../../platform/song_trash_service.dart';

/// Who asks before a delete.
enum DeleteWithoutAskingState {
  /// Before Android 12: Android always asks and nothing can change that.
  notAvailable,

  /// Android's "Media management" is off for the app, so Android asks.
  androidAsks,

  /// Media management is on, but the user switched Delete without asking off: Suzu asks.
  suzuAsks,

  /// Nobody asks.
  on,
}

/// Settings › Library › Delete without asking: the user's choice, on top of Android's "Media
/// management". The row calls [refresh] when the app comes back, because the user can take that
/// access away in the Settings app. Null until the first read.
class DeleteWithoutAskingViewModel extends Notifier<DeleteWithoutAskingState?> {
  /// Whether [switchOn] opened Android's page; cleared by the next [refresh].
  bool _isBackFromSettings = false;

  @override
  DeleteWithoutAskingState? build() {
    unawaited(refresh());
    return null;
  }

  DeleteWithoutAskingStore get _store => ref.read(deleteWithoutAskingStoreProvider);

  /// Reads the access and the choice again. True when the user just allowed it on the page
  /// [switchOn] opened, so the row can say so once (design `stgm-media-set`).
  Future<bool> refresh() async {
    final access = await ref.read(songTrashServiceProvider).mediaManagementAccess();
    if (!ref.mounted) return false;
    final isWanted = await _store.read();
    if (!ref.mounted) return false;
    final wasOpened = _isBackFromSettings;
    _isBackFromSettings = false;
    state = switch (access) {
      MediaManagementAccess.notAvailable => DeleteWithoutAskingState.notAvailable,
      MediaManagementAccess.off => DeleteWithoutAskingState.androidAsks,
      MediaManagementAccess.on when isWanted => DeleteWithoutAskingState.on,
      MediaManagementAccess.on => DeleteWithoutAskingState.suzuAsks,
    };
    return wasOpened && state == DeleteWithoutAskingState.on;
  }

  /// Switches it on. Without Android's access this opens its page, where only the user can allow
  /// it. False when no settings page could be opened.
  Future<bool> switchOn() async {
    final needsAndroidPage = state == DeleteWithoutAskingState.androidAsks;
    await _store.save(isOn: true);
    if (!ref.mounted) return true;
    if (!needsAndroidPage) {
      await refresh();
      return true;
    }
    try {
      await ref.read(songTrashServiceProvider).openMediaManagementSettings();
      _isBackFromSettings = true;
      return true;
    } on PlatformException {
      return false;
    }
  }

  /// Switches it off in Suzu only; Android's access stays as it is.
  Future<void> switchOff() async {
    await _store.save(isOn: false);
    if (ref.mounted) await refresh();
  }
}

final deleteWithoutAskingProvider =
    NotifierProvider.autoDispose<DeleteWithoutAskingViewModel, DeleteWithoutAskingState?>(
      DeleteWithoutAskingViewModel.new,
    );
