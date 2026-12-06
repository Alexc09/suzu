import 'dart:async';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../platform/providers.dart';
import '../../../platform/song_trash_service.dart';

/// Settings › Library › Delete without asking: reads whether Android's "Media management" is on
/// and opens its system page. The row calls [refresh] when the app comes back from Settings.
/// Null until the first read.
class DeleteWithoutAskingViewModel extends Notifier<MediaManagementAccess?> {
  /// The access when [openSettings] opened Android's page; cleared by the next [refresh].
  MediaManagementAccess? _accessBeforeSettings;

  @override
  MediaManagementAccess? build() {
    unawaited(refresh());
    return null;
  }

  /// Reads the access again (it changes while the user is in the Settings app). Returns the new
  /// access when the user turned it on or off on the page [openSettings] opened, so the row can
  /// say so once (design `stgm-media-set`); null when nothing changed.
  Future<MediaManagementAccess?> refresh() async {
    final access = await ref.read(songTrashServiceProvider).mediaManagementAccess();
    if (!ref.mounted) return null;
    final before = _accessBeforeSettings;
    _accessBeforeSettings = null;
    state = access;
    final isSwitched = before != access && _isOnOrOff(before) && _isOnOrOff(access);
    return isSwitched ? access : null;
  }

  static bool _isOnOrOff(MediaManagementAccess? access) =>
      access == MediaManagementAccess.on || access == MediaManagementAccess.off;

  /// Opens Android's "Media management" page. False when no settings page could be opened.
  Future<bool> openSettings() async {
    try {
      final before = state;
      await ref.read(songTrashServiceProvider).openMediaManagementSettings();
      _accessBeforeSettings = before;
      return true;
    } on PlatformException {
      return false;
    }
  }
}

final deleteWithoutAskingProvider =
    NotifierProvider.autoDispose<DeleteWithoutAskingViewModel, MediaManagementAccess?>(
      DeleteWithoutAskingViewModel.new,
    );
