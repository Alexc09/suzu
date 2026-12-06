import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../platform/models.dart';
import '../../platform/player_service.dart';
import '../../platform/providers.dart';
import 'app_navigation.dart';

/// "Couldn't play “Title”, so it was skipped." or "Couldn't play “Title”." (the player stopped);
/// without the title when it is not known.
String songFailureMessage(AppLocalizations l10n, String? title, {required bool isSkipped}) =>
    switch ((title, isSkipped)) {
      (final String title, true) => l10n.playerSongFailedSkipped(title),
      (final String title, false) => l10n.playerSongFailed(title),
      (null, true) => l10n.playerSongFailedNoTitleSkipped,
      (null, false) => l10n.playerSongFailedNoTitle,
    };

/// Tells the user in plain words when the playback service could not play a song, instead of
/// the player stopping silently (R1-A01). The service itself moves on to the next song.
class PlayerFailureMessages {
  PlayerFailureMessages({
    required PlayerService player,
    required Future<String?> Function(int songId) titleOf,
    required void Function(SongFailure failure, String? title) show,
  }) : _subscription = player.failures.listen(null) {
    _subscription.onData((failure) => unawaited(_tell(failure, titleOf, show)));
  }

  final StreamSubscription<SongFailure> _subscription;

  Future<void> _tell(
    SongFailure failure,
    Future<String?> Function(int songId) titleOf,
    void Function(SongFailure failure, String? title) show,
  ) async {
    String? title;
    try {
      title = await titleOf(failure.songId);
    } on Object {
      title = null; // The message still shows, without the title.
    }
    show(failure, title);
  }

  Future<void> dispose() => _subscription.cancel();
}

/// Read once by the main shell.
final playerFailureMessagesProvider = Provider<void>((ref) {
  final key = ref.watch(rootNavigatorKeyProvider);
  final library = ref.watch(libraryRepositoryProvider);
  final messages = PlayerFailureMessages(
    player: ref.watch(playerServiceProvider),
    titleOf: (songId) async => (await library.songsByIds([songId])).firstOrNull?.title,
    show: (failure, title) {
      if (key.currentContext == null) return; // Not on screen: nobody to tell.
      final l10n = appL10nOf(key);
      showRootSnackBar(key, message: songFailureMessage(l10n, title, isSkipped: failure.isSkipped));
    },
  );
  ref.onDispose(messages.dispose);
});
