import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/queue/song_copies.dart';
import '../../core/settings/ai_enabled.dart';
import '../../core/shuffle/list_source.dart';
import '../../core/shuffle/shuffle_choice.dart';
import '../../core/shuffle/shuffle_sheet.dart';
import '../../core/shuffle/similarity_check.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/analysis/analysis_running.dart';
import '../../data/providers.dart';
import '../../features/player_bar/player_bar.dart';
import '../../platform/providers.dart';
import 'app_navigation.dart';
import 'shuffle_message.dart';

/// Every way into shuffle (design 2026-12-05): a list page's Shuffle button (tap = plain
/// Shuffle, ▾ = the Shuffle sheet), Now playing's button (tap = on / off, long-press = sheet),
/// the Queue's Shuffle row and empty state, the notification's button (each tap = the next kind),
/// and a snackbar's "Options". A shuffle covers the list
/// the user is in (user decision, 2026-12-05). Every queue change goes through the player bar's
/// [PlayerController], one bridge call each. The message after it comes only when the order was
/// used: a list started, or a kind picked, while it was worked out has replaced it.
class ShuffleFlow {
  ShuffleFlow(this._ref);

  final Ref _ref;

  PlayerController get _controller => _ref.read(playerControllerProvider.notifier);

  /// A list page's Shuffle button for [songIds], played as [listName]. A plain Shuffle at once,
  /// or the Shuffle sheet first when [withOptions]. [isWholeLibrary]: the list holds every song.
  Future<void> shuffleList(
    BuildContext context,
    List<int> songIds, {
    required String listName,
    bool isWholeLibrary = false,
    bool withOptions = false,
    ListSource source = ListSource.other,
    int? listId,
    String? listKey,
  }) async {
    if (songIds.isEmpty) return;
    var kind = ShuffleKind.random;
    if (withOptions) {
      final options = ShuffleSheetOptions(
        place: ShuffleSheetPlace.listPage,
        listName: listName,
        songCount: songIds.length,
        isWholeLibrary: isWholeLibrary,
        similarity: await _similarityCheck(songIds),
      );
      if (!context.mounted) return;
      final picked = await showShuffleSheet(context, options);
      if (picked == null) return;
      kind = picked;
    }
    final isUsed = await _controller.playShuffled(
      songIds,
      listName: listName,
      kind: kind,
      isWholeLibrary: isWholeLibrary,
      source: source,
      listId: listId,
      listKey: listKey,
    );
    if (isUsed) await _announce(kind, isNewList: true);
  }

  /// The Shuffle sheet for what plays now (Queue › Shuffle row, Now playing's long-press, a
  /// snackbar's "Options"). With nothing playing, it is the sheet for the whole library.
  Future<void> changeShuffle(BuildContext context) async {
    if (!_isPlaying) {
      final library = await _librarySongIds();
      if (!context.mounted) return;
      return shuffleList(
        context,
        library,
        listName: AppLocalizations.of(context).shuffleScopeWholeLibrary,
        isWholeLibrary: true,
        withOptions: true,
      );
    }
    final session = _ref.read(playerControllerProvider);
    final scopeSongIds = session.isWholeLibrary ? null : session.listSongIds;
    final options = ShuffleSheetOptions(
      place: ShuffleSheetPlace.playing,
      listName: session.listName!,
      songCount: session.isWholeLibrary
          ? await _ref.read(libraryRepositoryProvider).presentSongCount()
          : session.listSongIds.length,
      isWholeLibrary: session.isWholeLibrary,
      currentKind: session.shuffleKind,
      similarity: await _similarityCheck(scopeSongIds),
    );
    if (!context.mounted) return;
    final picked = await showShuffleSheet(context, options);
    final isUnchanged = picked == _ref.read(playerControllerProvider).shuffleKind;
    if (picked == null || isUnchanged) return;
    if (await _controller.setShuffle(picked)) await _announce(picked);
  }

  /// Now playing's shuffle button (user pick 2026-12-10, "Tap goes round"): each tap goes on
  /// to the next kind in the same round as the notification ([kindAfterTap]). Its message says
  /// what the new kind is: plain Shuffle adds "Tap again for Shuffle by similarity" when that
  /// comes next, and Shuffle by similarity says what it does.
  Future<void> tapShuffle() async {
    final (:next, :check) = await _round();
    // The button shows the new kind now; the queue is reordered meanwhile.
    final reorder = _controller.setShuffle(next);
    // Plain Shuffle's message says whether Shuffle by similarity comes next.
    final tapCheck = next == ShuffleKind.random ? await _playingSimilarityCheck() : check;
    if (await reorder) await _announce(next, isButtonTap: true, check: tapCheck);
  }

  /// What a tap on Now playing's or the notification's Shuffle button turns on: Shuffle, then
  /// Shuffle by similarity (left out when it can't run on what plays now), then off.
  Future<ShuffleKind> kindAfterTap() async => (await _round()).next;

  /// The next kind in the round, and the similarity check it was decided on (null when the
  /// round did not need one).
  Future<({ShuffleKind next, SimilarityCheck? check})> _round() async {
    switch (_ref.read(playerControllerProvider).shuffleKind) {
      case ShuffleKind.off:
        return (next: ShuffleKind.random, check: null);
      case ShuffleKind.random:
        final check = await _playingSimilarityCheck();
        return (next: check.isAvailable ? ShuffleKind.similarity : ShuffleKind.off, check: check);
      case ShuffleKind.similarity:
        return (next: ShuffleKind.off, check: null);
    }
  }

  /// [_similarityCheck] for the songs a shuffle of what plays now covers.
  Future<SimilarityCheck> _playingSimilarityCheck() {
    final session = _ref.read(playerControllerProvider);
    return _similarityCheck(session.isWholeLibrary ? null : session.listSongIds);
  }

  /// The Shuffle button on the media notification and the lock screen.
  Future<void> onNotificationTap() async {
    final kind = await kindAfterTap();
    if (await _controller.setShuffle(kind)) await _announce(kind);
  }

  /// The empty Queue's "Shuffle whole library": every other library song after the current one,
  /// in random order. Playing from then names the whole library.
  Future<void> shuffleWholeLibrary(BuildContext context) async {
    final wholeLibraryName = AppLocalizations.of(context).shuffleScopeWholeLibrary;
    final isUsed = await _controller.shuffleWholeLibrary(
      listName: wholeLibraryName,
      kind: ShuffleKind.random,
    );
    if (isUsed) await _announce(ShuffleKind.random, isNewList: true);
  }

  /// The AI features were turned off: "Shuffle by similarity" becomes plain Shuffle (design
  /// 2026-12-05), and a snackbar says so.
  Future<void> onAiTurnedOff() async {
    if (_ref.read(playerControllerProvider).shuffleKind != ShuffleKind.similarity) {
      return;
    }
    if (!await _controller.setShuffle(ShuffleKind.random)) return;
    final context = _ref.read(rootNavigatorKeyProvider).currentContext;
    // The app is not on screen yet: nobody to tell.
    if (context == null || !context.mounted) return;
    showAppSnackBar(context, message: AppLocalizations.of(context).shuffleAiOffFallback);
  }

  bool get _isPlaying =>
      _ref.read(playerControllerProvider).listName != null &&
      _ref.read(playerServiceProvider).state.hasQueue;

  Future<List<int>> _librarySongIds() async => [
    for (final song in await _ref.read(libraryRepositoryProvider).watchPresentSongs().first)
      song.id,
  ];

  /// Whether "Shuffle by similarity" can run on [songIds] (the whole library when null).
  Future<SimilarityCheck> _similarityCheck(List<int>? songIds) async {
    // Read before the first await: the app may be closing while the counts are read.
    final sound = _ref.read(soundRepositoryProvider);
    final library = _ref.read(libraryRepositoryProvider);
    final progress = _ref.read(analysisProgressSourceProvider);
    final isAiOn = _ref.read(aiEnabledProvider);
    final libraryAnalysed = await sound.analysedSongCount(null);
    return SimilarityCheck(
      isAiOn: isAiOn,
      libraryAnalysedCount: libraryAnalysed,
      analysedCount: songIds == null ? libraryAnalysed : await sound.analysedSongCount(songIds),
      songCount: songIds?.length ?? await library.presentSongCount(),
      // The source sends its current value first.
      isAnalysing: (await progress.watchProgress().first).isActive,
    );
  }

  /// [listSongIds] without the songs the user removed from the queue: those are not shuffled.
  List<int> _stillInQueue(List<int> listSongIds) {
    final inQueue = copiesIn(_ref.read(playerServiceProvider).state.queueSongIds).toSet();
    return [
      for (final copy in copiesIn(listSongIds))
        if (inQueue.contains(copy)) copy.songId,
    ];
  }

  /// The snackbar after a shuffle change: "Shuffling 6 songs from playlist “Late night”" with
  /// "Options" (opens the sheet for what plays now), or "Shuffle off · back to the list order".
  /// After a tap of Now playing's button ([isButtonTap]) it says what the kind is instead
  /// ([shuffleTapMessage]), from [check] on the songs the shuffle covers. A list that was just
  /// started ([isNewList]) is in the queue whole; the player may not have said so yet.
  Future<void> _announce(
    ShuffleKind kind, {
    bool isButtonTap = false,
    bool isNewList = false,
    SimilarityCheck? check,
  }) async {
    final key = _ref.read(rootNavigatorKeyProvider);
    // The app is not on screen yet: nobody to tell.
    if (key.currentContext == null) return;
    final session = _ref.read(playerControllerProvider);
    // Another list started since the order was used (a button's similarity check takes a moment).
    if (session.shuffleKind != kind) return;
    final library = _ref.read(libraryRepositoryProvider);
    final sound = _ref.read(soundRepositoryProvider);
    final libraryCount = await library.presentSongCount();
    final songIds = isNewList ? session.listSongIds : _stillInQueue(session.listSongIds);
    final isWholeLibrary = session.isWholeLibrary && songIds.length == session.listSongIds.length;
    final count = kind == ShuffleKind.similarity
        ? await sound.analysedSongCount(isWholeLibrary ? null : songIds)
        : songIds.length;
    final context = key.currentContext;
    if (context == null || !context.mounted) return;
    final l10n = AppLocalizations.of(context);
    final message = shuffleMessage(
      l10n,
      kind: kind,
      source: session.source,
      name: session.listName ?? '',
      count: count,
      isWholeLibrary: isWholeLibrary,
      libraryCount: libraryCount,
    );
    showAppSnackBar(
      context,
      message: isButtonTap
          ? shuffleTapMessage(l10n, kind: kind, listMessage: message, check: check)
          : message,

      action: kind == ShuffleKind.off
          ? null
          : (
              label: l10n.shuffleOptions,
              onPressed: () {
                final now = key.currentContext;
                if (now != null) changeShuffle(now);
              },
            ),
    );
  }
}

final shuffleFlowProvider = Provider<ShuffleFlow>(ShuffleFlow.new);
