import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/delete/delete_songs_seam.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/word_in_sentence.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/settings/ai_enabled.dart';
import '../../core/shuffle/shuffle_choice.dart';
import '../../core/shuffle/shuffle_kind_icon.dart';
import '../../core/widgets/double_tap_guard.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/long_reorderable_sliver_list.dart';
import '../../core/widgets/long_sliver_list.dart';
import '../../core/widgets/page_bar.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/settings_group.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/providers.dart';
import '../../platform/models.dart';
import 'dropped_song.dart';
import 'queue_group_heading.dart';
import 'queue_history.dart';
import 'queue_host.dart';
import 'queue_now_playing_card.dart';
import 'queue_row.dart';
import 'queue_show_more.dart';
import 'queue_view_model.dart';

/// The Queue page, opened from the bottom (spec §4.17): the song that plays, Shuffle, the
/// songs the user added and Up next. Reorder by dragging, swipe left to remove, ⋮ › Play next.
class QueuePage extends ConsumerWidget {
  const QueuePage({super.key});

  static Route<void> route() =>
      MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => const QueuePage());

  /// Space under the last row: `.q` 24 plus `.opage-body` 24, above the gesture area.
  static const double _endSpace = 48;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(queueViewModelProvider);
    final session = ref.watch(queueSessionProvider);
    final viewModel = ref.read(queueViewModelProvider.notifier);
    final pageSize = ref.watch(tuningProvider).queue.pageSize;
    return PageScaffold(
      title: l10n.queueTitle,
      backIcon: AppIcons.keyboardArrowDown,
      backTooltip: l10n.queueClose,
      body: state == null
          ? const PageStillContent(child: SingleChildScrollView(child: ListSkeleton()))
          : PageScrollbar(
              child: CustomScrollView(
                slivers: [
                  const SliverToBoxAdapter(child: PageTopSpace()),
                  if (state.current != null) ...[
                    SliverToBoxAdapter(
                      child: QueueHistoryButton(
                        count: state.historyCount,
                        isOpen: state.isHistoryOpen,
                        onToggle: viewModel.toggleHistory,
                      ),
                    ),
                    if (state.isHistoryOpen && state.history.isNotEmpty) ...[
                      LongSliverList.builder(
                        itemCount: state.history.length,
                        itemBuilder: (context, index) {
                          final entry = state.history[index];
                          return QueueHistoryRow(
                            key: ValueKey('history-${entry.queueIndex}-${entry.song.id}'),
                            entry: entry,
                            onTap: () {
                              // The list moves to that song.
                              DoubleTapGuard.ignoreSecondTap(context);
                              viewModel.playAt(entry);
                            },
                          );
                        },
                      ),
                      if (state.historyCount > state.history.length)
                        SliverToBoxAdapter(
                          child: QueueHistoryNote(
                            shown: state.history.length,
                            total: state.historyCount,
                          ),
                        ),
                    ],
                    SliverToBoxAdapter(
                      child: QueueNowPlayingCard(
                        song: state.current!,
                        isPlaying: state.isPlaying,
                        listName: session.listName,
                      ),
                    ),
                  ],
                  SliverToBoxAdapter(
                    child: _ShuffleRow(
                      kind: session.shuffleKind,
                      onTap: () => viewModel.chooseShuffle(context),
                    ),
                  ),
                  if (state.isEmpty)
                    SliverToBoxAdapter(
                      child: _EmptyQueue(
                        hasMoreLikeThis: !isOpenedFile(state.current?.id ?? 0),
                        onShuffle: () => viewModel.shuffleWholeLibrary(context),
                        onMoreLikeThis: () => _playMoreLikeThis(context, viewModel),
                      ),
                    )
                  else ...[
                    if (state.addedByYou.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: QueueGroupHeading(
                          title: l10n.queueAddedByYou,
                          count: l10n.queueAddedByYouCount(l10n.songCount(state.addedByYou.length)),
                          actionLabel: l10n.queueClear,
                          onAction: () => _clearAddedByYou(context, viewModel),
                        ),
                      ),
                      _Group(key: const ValueKey('addedByYou'), entries: state.addedByYou),
                    ],
                    if (state.upNext.isNotEmpty || state.hiddenUpNextCount > 0) ...[
                      SliverToBoxAdapter(
                        child: QueueGroupHeading(
                          title: state.addedByYou.isEmpty || session.listName == null
                              ? l10n.queueUpNext
                              : l10n.queueThenFrom(session.listName!),
                          count: _upNextCount(
                            l10n,
                            state.upNext.length + state.hiddenUpNextCount,
                            session.shuffleKind,
                          ),
                        ),
                      ),
                      _Group(key: const ValueKey('upNext'), entries: state.upNext),
                    ],
                    if (state.hiddenUpNextCount > 0)
                      SliverToBoxAdapter(
                        child: QueueShowMore(
                          hiddenCount: state.hiddenUpNextCount,
                          nextCount: min(pageSize, state.hiddenUpNextCount),
                          onPressed: () {
                            DoubleTapGuard.ignoreSecondTap(context);
                            viewModel.showMore();
                          },
                        ),
                      ),
                  ],
                  SliverToBoxAdapter(
                    child: SizedBox(height: MediaQuery.paddingOf(context).bottom + _endSpace),
                  ),
                ],
              ),
            ),
    );
  }

  Future<void> _playMoreLikeThis(BuildContext context, QueueViewModel viewModel) async {
    final l10n = AppLocalizations.of(context);
    // The page may close while the songs are looked up.
    final messengerContext = Navigator.of(context).context;
    var message = l10n.nowPlayingMoreLikeNone;
    try {
      if (await viewModel.playMoreLikeThis()) return;
    } on Object catch (error, stack) {
      debugPrint('Queue: could not play more like this: $error\n$stack');
      message = l10n.nowPlayingMoreLikeError;
    }
    if (messengerContext.mounted) showAppSnackBar(messengerContext, message: message);
  }

  Future<void> _clearAddedByYou(BuildContext context, QueueViewModel viewModel) async {
    DoubleTapGuard.ignoreSecondTap(context);
    final (count, undo) = await viewModel.clearAddedByYou();
    if (count == 0 || !context.mounted) return;
    final l10n = AppLocalizations.of(context);
    showAppSnackBar(context, message: l10n.queueCleared(count), onUndo: undo);
  }
}

/// Songs titles longer than this are cut in the Removed pop-up (`tonal-queue.js` removeAt()).
const int _snackTitleMax = 28;

/// "Removed “A very long song title that goes…”": the first 27 characters and "…" past 28.
String shortSnackTitle(String title) {
  final characters = title.characters;
  if (characters.length <= _snackTitleMax) return title;
  return '${characters.take(_snackTitleMax - 1)}…';
}

/// "12 songs", with " · shuffled" or " · shuffled by similarity" while a shuffle is on.
String _upNextCount(AppLocalizations l10n, int count, ShuffleKind kind) {
  final songs = l10n.songCount(count);
  return switch (kind) {
    ShuffleKind.off => songs,
    ShuffleKind.random => l10n.shuffleUpNextShuffled(songs),
    ShuffleKind.similarity => l10n.shuffleUpNextShuffledBySimilarity(songs),
  };
}

/// The one Shuffle row (design 2026-12-05): what is on now, in a card; a tap opens the Shuffle
/// sheet.
class _ShuffleRow extends StatelessWidget {
  const _ShuffleRow({required this.kind, required this.onTap});

  final ShuffleKind kind;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final (title, subtitle) = switch (kind) {
      ShuffleKind.off => (l10n.shuffleRowOff, l10n.shuffleKindOffDetail),
      ShuffleKind.random => (l10n.shuffleRowOn, l10n.shuffleKindRandomDetail),
      ShuffleKind.similarity => (l10n.shuffleRowSimilarityOn, l10n.shuffleRowSimilarityDetail),
    };
    return OptionList(
      bottom: AppSpacing.sm,
      children: [
        OptionRow(
          tileChild: ShuffleKindIcon(
            // Off still shows the shuffle icon.
            kind: kind == ShuffleKind.off ? ShuffleKind.random : kind,
            isInTile: true,
          ),
          title: title,
          subtitle: subtitle,
          trailing: Icon(AppIcons.chevronRight, color: colors.onSurfaceVariant),
          onTap: onTap,
        ),
      ],
    );
  }
}

/// One reorderable group; a song moves only inside its group (spec §4.17). While a finger holds a
/// song the group shows the songs as they were when the drag began: the next song may start
/// meanwhile, and its rows would then hold other songs than the finger took and passed. A dropped
/// song stays where it was dropped while the player still moves it.
class _Group extends ConsumerStatefulWidget {
  const _Group({super.key, required this.entries});

  final List<QueueEntry> entries;

  @override
  ConsumerState<_Group> createState() => _GroupState();
}

class _GroupState extends ConsumerState<_Group> {
  /// Null while no song is dragged.
  List<QueueEntry>? _entriesAtDragStart;

  /// Counts the drags, so the end of one does not end the next.
  int _drag = 0;

  /// The songs the player still moves, in the order they were dropped.
  final List<DroppedSong> _dropped = [];

  Future<void> _withUndo(Future<QueueUndo> Function() change, String message) async {
    final host = ref.read(queueHostProvider);
    try {
      final undo = await change();
      if (mounted) showAppSnackBar(context, message: message, onUndo: undo);
    } catch (error) {
      // Another copy of this song plays, or this one started just now.
      if (!host.isSongPlayingError(error)) rethrow;
      if (mounted) {
        showAppSnackBar(context, message: AppLocalizations.of(context).mixesSongIsPlaying);
      }
    }
  }

  Future<void> _drop(List<QueueEntry> entries, int from, int to) async {
    if (to == from) return;
    final others = [...entries]..removeAt(from);
    final song = DroppedSong(
      entries[from],
      above: others.sublist(0, to),
      below: others.sublist(to),
    );
    setState(() {
      _entriesAtDragStart = null;
      _dropped.add(song);
    });
    try {
      await ref
          .read(queueViewModelProvider.notifier)
          .move(song.entry, above: song.above, below: song.below);
    } finally {
      // Moved or not, the queue itself is right now.
      if (mounted) setState(() => _dropped.remove(song));
    }
  }

  void _onDragOver(int drag) {
    if (mounted && drag == _drag) setState(() => _entriesAtDragStart = null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(queueViewModelProvider.notifier);
    final deleteSongs = ref.watch(deleteSongsProvider);
    final entries =
        _entriesAtDragStart ??
        _dropped.fold<List<QueueEntry>>(widget.entries, (shown, song) => song.placedIn(shown));
    return LongReorderableSliverList(
      itemCount: entries.length,
      onReorderStart: (_) {
        _drag++;
        _entriesAtDragStart = entries;
      },
      proxyDecorator: (row, _, _) {
        final drag = _drag;
        return _DraggedRow(onGone: () => _onDragOver(drag), child: row);
      },
      onReorderItem: (from, to) => unawaited(_drop(entries, from, to)),
      itemBuilder: (context, index) {
        final entry = entries[index];
        return QueueRow(
          key: ValueKey('${entry.queueIndex}-${entry.song.id}'),
          index: index,
          entry: entry,
          onTap: () {
            // The list moves to that song.
            DoubleTapGuard.ignoreSecondTap(context);
            viewModel.playAt(entry);
          },
          onRemove: () => _withUndo(
            () => viewModel.remove(entry),
            l10n.queueRemoved(shortSnackTitle(entry.song.title)),
          ),
          onPlayNext: () =>
              _withUndo(() => viewModel.playNext(entry), l10n.queuePlaysNext(entry.song.title)),
          // The queue is not a song list of its own: the Undo floats (no place).
          onDelete: () => deleteSongs(context, [entry.song.id]),
        );
      },
    );
  }
}

/// The row under the finger. It is gone when the drag is over, however it ended; Flutter's list
/// does not tell of a cancelled drag.
class _DraggedRow extends StatefulWidget {
  const _DraggedRow({required this.onGone, required this.child});

  final VoidCallback onGone;
  final Widget child;

  @override
  State<_DraggedRow> createState() => _DraggedRowState();
}

class _DraggedRowState extends State<_DraggedRow> {
  @override
  void dispose() {
    final onGone = widget.onGone;
    // The tree is locked now.
    WidgetsBinding.instance.addPostFrameCallback((_) => onGone());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _EmptyQueue extends ConsumerWidget {
  const _EmptyQueue({
    required this.hasMoreLikeThis,
    required this.onShuffle,
    required this.onMoreLikeThis,
  });

  /// Design `.q-empty { padding: 32px 24px 24px }`.
  static const EdgeInsets _padding = EdgeInsets.fromLTRB(24, 32, 24, 24);

  /// False for a file opened from another app: it is never analysed.
  final bool hasMoreLikeThis;
  final VoidCallback onShuffle;
  final VoidCallback onMoreLikeThis;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isMoreLikeThisShown = hasMoreLikeThis && ref.watch(aiEnabledProvider);
    final songCount = ref.watch(queueLibrarySongCountProvider).value;
    return EmptyState(
      padding: _padding,
      actionsGap: AppSpacing.lg,
      icon: AppIcons.queueMusic,
      title: l10n.queueEmptyTitle,
      message: l10n.queueEmptyMessage,
      actions: [
        PillButton(
          label: l10n.shuffleWholeLibrary,
          icon: AppIcons.shuffle,
          style: PillButtonStyle.tonal,
          onPressed: onShuffle,
        ),
        if (isMoreLikeThisShown)
          PillButton(
            label: l10n.queuePlayMoreLikeThis,
            icon: AppIcons.autoAwesome,
            style: PillButtonStyle.outline,
            onPressed: onMoreLikeThis,
          ),
        Text(
          joinSentences(l10n, [
            if (songCount != null) l10n.shuffleEmptyQueueHint(songCount),
            if (isMoreLikeThisShown) l10n.shuffleEmptyQueueMoreLikeThisHint,
          ]),
          textAlign: TextAlign.center,
          style: context.appText.caption.copyWith(color: context.colors.onSurfaceVariant),
        ),
      ],
    );
  }
}
