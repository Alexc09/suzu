import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/delete/delete_undo_card.dart';
import '../../core/delete/in_list_undo.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/selection/selectable_song_list.dart';
import '../../core/selection/song_selection.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/floating_message.dart';
import '../../core/widgets/song_cover.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../data/settings/delete_without_asking_store.dart';
import '../../features/library/library_song_row.dart' show libraryRowArtworkPx;
import '../../features/player_bar/song_queue_items.dart';
import '../../platform/artwork_cache.dart';
import '../../platform/pigeon_system_service.dart';
import '../../platform/providers.dart';
import '../../platform/song_trash_service.dart';
import '../wiring/app_navigation.dart';
import 'delete_confirm_sheet.dart';
import 'song_deleter.dart';

/// Tells a screen reader (TalkBack) [message] without moving its focus.
typedef ScreenReaderAnnounce = void Function(BuildContext context, String message);

/// The real announcer; tests swap in one that records what was said.
final screenReaderAnnounceProvider = Provider<ScreenReaderAnnounce>((ref) => _sendAnnouncement);

void _sendAnnouncement(BuildContext context, String message) {
  SemanticsService.sendAnnouncement(View.of(context), message, Directionality.of(context));
}

/// "Delete from phone" from a song menu or selection mode (design tonal-select.js `doDelete`,
/// `showUndo`, `doRestore`): deletes, then shows the Undo the user picked. Android asks
/// first, or Suzu does ([_isAllowed]), or nobody when Delete without asking is on. The Undo: the In-list strip where a single song's row was when that row is on screen, else the
/// Slim card for one song or the Card + timer for several.
class DeleteFlow {
  DeleteFlow(this._ref);

  final Ref _ref;

  /// Long enough never to end first: the card's own countdown closes the snackbar, and with a
  /// screen reader on it stays until replaced or swiped away.
  static const Duration _snackBarLimit = Duration(days: 1);

  /// The most covers the card's stack draws.
  static const int _maxCovers = 3;

  /// A delete never waits longer than this for the covers of its card.
  static const Duration _longestCoverWait = Duration(seconds: 1);

  SongDeleter get _deleter => _ref.read(songDeleterProvider);
  GlobalKey<NavigatorState> get _rootKey => _ref.read(rootNavigatorKeyProvider);

  Future<void> delete(BuildContext context, List<int> songIds, {SongListPlace? place}) async {
    if (songIds.isEmpty) return;
    _ref.read(songSelectionProvider.notifier).exit();
    // Checked before the delete, while the row is still in its list. A list the delete empties
    // shows its empty state and has no row to put the strip after, so it gets the card.
    final onlySongId = songIds.toSet().length == 1 ? songIds.first : null;
    final inListPlace =
        onlySongId != null &&
            place != null &&
            place.songIds.any((id) => id != onlySongId) &&
            _ref.read(songRowLocatorProvider).isOnScreen(place.listKey, onlySongId)
        ? place
        : null;

    if (!await _isAllowed(songIds.toSet())) return;
    if (inListPlace == null) await _keepCoversFor(songIds);
    final SongDeleteOutcome outcome;
    try {
      outcome = await _deleter.delete(songIds);
    } on PlatformException catch (error) {
      // Another Android prompt is open; the user is busy with it, so nothing to say.
      if (error.code == PigeonSystemService.pickerBusyCode) return;
      rethrow;
    }
    switch (outcome) {
      case NothingDeleted():
        return;
      case DeleteNotSupported():
        final rootContext = _rootKey.currentContext;
        if (rootContext == null || !rootContext.mounted) return; // Not on screen: nobody to tell.
        showAppSnackBar(
          rootContext,
          message: AppLocalizations.of(rootContext).deleteNeedsAndroid11,
        );
      case SongsDeleted(:final deleted):
        await _showUndo(deleted, inListPlace: inListPlace);
    }
  }

  /// Suzu's own question, for when Android would not ask but the user wants to be asked. True
  /// when the delete may go on.
  Future<bool> _isAllowed(Set<int> songIds) async {
    final access = await _ref.read(songTrashServiceProvider).mediaManagementAccess();
    if (access != MediaManagementAccess.on) return true;
    if (await _ref.read(deleteWithoutAskingStoreProvider).read()) return true;
    final songs = await _ref.read(libraryRepositoryProvider).songsByIds(songIds);
    final present = [
      for (final song in songs)
        if (!song.isMissing) song,
    ];
    if (present.isEmpty) return false; // Already gone: nothing to ask about or to delete.
    final rootContext = _rootKey.currentContext;
    if (rootContext == null || !rootContext.mounted) return false; // Nobody to ask.
    final isConfirmed = await showAppBottomSheet<bool>(
      context: rootContext,
      builder: (_) => DeleteConfirmSheet(
        songCount: present.length,
        title: present.length == 1 ? present.single.title : null,
      ),
    );
    return isConfirmed ?? false;
  }

  Future<void> _showUndo(DeletedSongs deleted, {SongListPlace? inListPlace}) async {
    final songs = songsInOrder(
      deleted.songIds,
      await _ref.read(libraryRepositoryProvider).songsByIds(deleted.songIds),
    );
    final titles = {for (final song in songs) song.id: song.title};
    final isOne = deleted.songIds.length == 1;
    final title = isOne ? titles[deleted.songIds.single] : null;
    final useStrip = isOne && inListPlace != null && title != null;
    final covers = useStrip ? const <CoverArt>[] : await _coversOf(songs);

    final rootContext = _rootKey.currentContext;
    if (rootContext == null || !rootContext.mounted) return;
    final l10n = AppLocalizations.of(rootContext);
    // A new Undo replaces the one before; that earlier delete stays.
    _ref.read(inListUndoProvider.notifier).hide();
    final messenger = ScaffoldMessenger.of(rootContext)..hideCurrentSnackBar();
    _announce(
      title == null
          ? l10n.deleteAnnounceMany(deleted.songIds.length)
          : l10n.deleteAnnounceOne(title),
    );

    if (useStrip) {
      _ref
          .read(inListUndoProvider.notifier)
          .show(
            InListUndo(
              listKey: inListPlace.listKey,
              songIdsBefore: inListPlace.songIds,
              songId: deleted.songIds.single,
              title: title,
              onUndo: () => unawaited(
                undoOrTell(
                  PageMessagePlace(messenger),
                  () => _undo(deleted, titles, isQuiet: true),
                ),
              ),
            ),
          );
      return;
    }

    late final ScaffoldFeatureController<SnackBar, SnackBarClosedReason> card;
    void undo() {
      card.close();
      unawaited(
        undoOrTell(PageMessagePlace(messenger), () => _undo(deleted, titles, isQuiet: false)),
      );
    }

    final content = isOne
        ? DeleteUndoSlimCard(
            covers: covers,
            title: title,
            count: 1,
            onUndo: undo,
            onTimeout: () => card.close(),
          )
        : DeleteUndoTimerCard(
            covers: covers,
            title: null,
            count: deleted.songIds.length,
            onUndo: undo,
            onTimeout: () => card.close(),
          );
    card = showFloatingMessage(
      messenger,
      kind: FloatingMessageKind.undoCard,
      content: content,
      duration: _snackBarLimit,
      dismissDirection: DismissDirection.horizontal,
    );
    card.closed.then((reason) {
      if (reason == SnackBarClosedReason.swipe) {
        _announce(l10n.deleteUndoClosedAnnounce(deleted.songIds.length));
      }
    });
  }

  /// Loads the card's covers while the files are still there: afterwards only the covers that some
  /// page has shown are known. The cover cache keeps them.
  Future<void> _keepCoversFor(List<int> songIds) async {
    try {
      final firstIds = songIds.take(_maxCovers).toList();
      final songs = await _ref.read(libraryRepositoryProvider).songsByIds(firstIds);
      await _coversOf(songs).timeout(_longestCoverWait);
    } on Object catch (error) {
      debugPrint('Delete: the card shows no cover: $error'); // The delete goes on without it.
    }
  }

  Future<List<CoverArt>> _coversOf(List<Song> songs) async {
    final artwork = _ref.read(artworkCacheProvider);
    final shown = songs.take(_maxCovers).toList();
    final bytes = await Future.wait([
      for (final song in shown) artwork.load(song.mediaStoreId, libraryRowArtworkPx),
    ]);
    return [
      for (var i = 0; i < shown.length; i++)
        CoverArt(seedKey: '${shown[i].id}', title: shown[i].title, artworkBytes: bytes[i]),
    ];
  }

  /// Puts the songs back. [isQuiet] (after the In-list strip's Undo, where the row simply comes
  /// back): "Restored" is only told to a screen reader; else it shows as a snackbar.
  Future<void> _undo(DeletedSongs deleted, Map<int, String> titles, {required bool isQuiet}) async {
    final List<int> back;
    try {
      back = await _deleter.undo(deleted);
    } on PlatformException catch (error) {
      // Another Android prompt is open; the user is busy with it, so nothing to say.
      if (error.code == PigeonSystemService.pickerBusyCode) return;
      rethrow;
    }
    if (back.isEmpty) return; // The user said no to Android's prompt.
    final rootContext = _rootKey.currentContext;
    if (rootContext == null || !rootContext.mounted) return;
    final l10n = AppLocalizations.of(rootContext);
    final backTitle = back.length == 1 ? titles[back.single] : null;
    final message = backTitle == null
        ? l10n.deleteRestoredMany(back.length)
        : l10n.deleteRestoredOne(backTitle);
    if (isQuiet) {
      _announce(message);
    } else {
      showAppSnackBar(rootContext, message: message);
    }
  }

  void _announce(String message) {
    final rootContext = _rootKey.currentContext;
    if (rootContext == null) return; // The app is not on screen: nobody to tell.
    _ref.read(screenReaderAnnounceProvider)(rootContext, message);
  }
}

final deleteFlowProvider = Provider<DeleteFlow>(DeleteFlow.new);
