import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/shuffle/shuffle_choice.dart';
import '../../core/shuffle/shuffle_sheet.dart';
import '../../data/providers.dart';
import '../../features/player_bar/player_bar.dart';
import '../../platform/providers.dart';

/// The Shuffle sheet's two ways in (user decision, 2026-12-04): a page's Shuffle button, and
/// Queue / Now playing. Works out what the sheet offers, opens it, and hands the pick to the
/// player bar's [PlayerController], whose every queue change is one bridge call.
class ShuffleFlow {
  ShuffleFlow(this._ref);

  final Ref _ref;

  PlayerController get _controller =>
      _ref.read(playerControllerProvider.notifier);

  /// A page's Shuffle button for [songIds], named [listName] when played as a list.
  Future<void> shuffleList(
    BuildContext context,
    List<int> songIds, {
    required String listName,
    bool isWholeLibrary = false,
  }) async {
    if (songIds.isEmpty) return;
    final sound = _ref.read(soundRepositoryProvider);
    final options = ShuffleSheetOptions(
      hasListScope: !isWholeLibrary,
      canUseSimilarityInList: await sound.hasSoundTags(songIds),
      canUseSimilarityInLibrary: await sound.hasSoundTags(null),
    );
    if (!context.mounted) return;
    final wholeLibraryName = AppLocalizations.of(
      context,
    ).shuffleScopeWholeLibrary;
    final choice = await showShuffleSheet(context, options);
    if (choice == null) return;
    await startListShuffle(
      _controller,
      choice,
      songIds: songIds,
      listName: listName,
      wholeLibraryName: wholeLibraryName,
    );
  }

  /// Queue › Shuffle, the empty queue's "Shuffle your library", and Now playing's shuffle
  /// button. With nothing playing, the list is the whole library.
  Future<void> changeShuffle(BuildContext context) async {
    final session = _ref.read(playerControllerProvider);
    final isPlaying =
        session.listName != null &&
        _ref.read(playerServiceProvider).state.hasQueue;
    if (!isPlaying) {
      final library = await _ref
          .read(libraryRepositoryProvider)
          .watchPresentSongs()
          .first;
      if (!context.mounted) return;
      final wholeLibraryName = AppLocalizations.of(
        context,
      ).shuffleScopeWholeLibrary;
      return shuffleList(
        context,
        [for (final song in library) song.id],
        listName: wholeLibraryName,
        isWholeLibrary: true,
      );
    }
    final sound = _ref.read(soundRepositoryProvider);
    final isWholeLibrary = session.shuffleScope == ShuffleScope.wholeLibrary;
    final options = ShuffleSheetOptions(
      hasListScope: !isWholeLibrary,
      offersOff: true,
      currentKind: session.shuffleKind,
      canUseSimilarityInList: await sound.hasSoundTags(session.listSongIds),
      canUseSimilarityInLibrary: await sound.hasSoundTags(null),
    );
    if (!context.mounted) return;
    final wholeLibraryName = AppLocalizations.of(
      context,
    ).shuffleScopeWholeLibrary;
    final choice = await showShuffleSheet(context, options);
    if (choice == null) return;
    await changeQueueShuffle(
      _controller,
      _ref.read(playerControllerProvider),
      choice,
      wholeLibraryName: wholeLibraryName,
    );
  }
}

/// Plays the pick from a page's Shuffle sheet. "Whole library" plays every library song and names
/// the list [wholeLibraryName], so "Playing from" says so.
Future<void> startListShuffle(
  PlayerController controller,
  ShuffleChoice choice, {
  required List<int> songIds,
  required String listName,
  required String wholeLibraryName,
}) {
  if (choice.kind == ShuffleKind.off) {
    throw ArgumentError.value(choice, 'choice', 'a page offers no Off');
  }
  return switch (choice.scope) {
    ShuffleScope.thisList => controller.playShuffled(
      songIds,
      listName: listName,
      kind: choice.kind,
    ),
    ShuffleScope.wholeLibrary => controller.playWholeLibraryShuffled(
      listName: wholeLibraryName,
      kind: choice.kind,
    ),
  };
}

/// Applies the pick from the Queue / Now playing Shuffle sheet to the songs after the current
/// one. Moving to "Whole library" fills them from the library; the current song keeps playing.
Future<void> changeQueueShuffle(
  PlayerController controller,
  PlaybackSession session,
  ShuffleChoice choice, {
  required String wholeLibraryName,
}) {
  final isAlreadyWholeLibrary =
      session.shuffleScope == ShuffleScope.wholeLibrary;
  if (choice.kind != ShuffleKind.off &&
      choice.scope == ShuffleScope.wholeLibrary &&
      !isAlreadyWholeLibrary) {
    return controller.shuffleWholeLibrary(
      listName: wholeLibraryName,
      kind: choice.kind,
    );
  }
  return controller.setShuffle(choice.kind);
}

final shuffleFlowProvider = Provider<ShuffleFlow>(ShuffleFlow.new);
