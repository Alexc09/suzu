import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/providers.dart';

/// Whether Suzu may show how far a save is in the phone's notifications. The words about it depend on this.
final songFileNotificationsProvider = NotifierProvider<SongFileNotifications, bool>(
  SongFileNotifications.new,
);

class SongFileNotifications extends Notifier<bool> {
  @override
  bool build() => true;

  /// Android asks the user nothing when they have answered for good.
  Future<void> ask() async {
    try {
      final isAllowed = await ref.read(libraryServiceProvider).requestNotificationPermission();
      if (ref.mounted) state = isAllowed;
    } catch (error, stack) {
      debugPrint('Could not ask for notifications: $error\n$stack');
    }
  }
}
