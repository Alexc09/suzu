import 'dart:async';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../platform/providers.dart';
import '../../../platform/song_trash_service.dart';

/// Settings › Library › Delete without asking: reads whether Android's "Media management" is on
/// and opens its system page. The row calls [refresh] when the app comes back from Settings.
/// Null until the first read.
class DeleteWithoutAskingViewModel extends Notifier<MediaManagementAccess?> {
  @override
  MediaManagementAccess? build() {
    unawaited(refresh());
    return null;
  }

  /// Reads the access again (it changes while the user is in the Settings app).
  Future<void> refresh() async {
    final access = await ref.read(songTrashServiceProvider).mediaManagementAccess();
    if (!ref.mounted) return;
    state = access;
  }

  /// Opens Android's "Media management" page. False when no settings page could be opened.
  Future<bool> openSettings() async {
    try {
      await ref.read(songTrashServiceProvider).openMediaManagementSettings();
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
