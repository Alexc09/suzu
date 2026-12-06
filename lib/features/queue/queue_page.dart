import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/delete/delete_songs_seam.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/settings/ai_enabled.dart';
import '../../core/shuffle/shuffle_choice.dart';
import '../../core/shuffle/shuffle_kind_icon.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/settings_group.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/providers.dart';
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

  /// The page bar's close button: 48 at 4 from the edge, then 4 to the title, so the title starts
  /// at 56 (`tonal-app.css` `.opage-bar`).
  static const double _leadingWidth = 56;

  /// Space under the last row: `.q` 24 plus `.opage-body` 24, above the gesture area.
  static const double _endSpace = 48;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(queueViewModelProvider);
    final session = ref.watch(queueSessionProvider);
    final viewModel = ref.read(queueViewModelProvider.notifier);
    final pageSize = ref.watch(tuningProvider).queue.pageSize;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: AppSizes.topBarHeight,
        leadingWidth: _leadingWidth,
        titleSpacing: 0,
        leading: Padding(
          padding: const EdgeInsetsDirectional.only(start: AppSizes.topBarSidePadding),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              tooltip: l10n.queueClose,
              icon: const Icon(AppIcons.keyboardArrowDown),
            ),
          ),
        ),
        title: Text(l10n.queueTitle),
        titleTextStyle: context.appText.pageBarTitle.copyWith(color: context.colors.onSurface),
      ),
      body: state == null
          ? const SingleChildScrollView(child: ListSkeleton())
          : CustomScrollView(
              slivers: [
                if (state.current != null) ...[
                  SliverToBoxAdapter(
                    child: QueueHistoryButton(
                      count: state.historyCount,
                      isOpen: state.isHistoryOpen,
                      onToggle: viewModel.toggleHistory,
                    ),
                  ),
                  if (state.isHistoryOpen && state.history.isNotEmpty) ...[
                    SliverList.builder(
                      itemCount: state.history.length,
                      itemBuilder: (context, index) {
                        final entry = state.history[index];
                        return QueueHistoryRow(
                          key: ValueKey('history-${entry.queueIndex}-${entry.song.id}'),
                          entry: entry,
                          onTap: () => viewModel.playAt(entry),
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
                      onShuffle: () => viewModel.shuffleWholeLibrary(context),
                      onMoreLikeThis: viewModel.playMoreLikeThis,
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
                    _Group(entries: state.addedByYou),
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
                    _Group(entries: state.upNext),
                  ],
                  if (state.hiddenUpNextCount > 0)
                    SliverToBoxAdapter(
                      child: QueueShowMore(
                        hiddenCount: state.hiddenUpNextCount,
                        nextCount: min(pageSize, state.hiddenUpNextCount),
                        onPressed: viewModel.showMore,
                      ),
                    ),
                ],
                SliverToBoxAdapter(
                  child: SizedBox(height: MediaQuery.paddingOf(context).bottom + _endSpace),
                ),
              ],
            ),
    );
  }

  Future<void> _clearAddedByYou(BuildContext context, QueueViewModel viewModel) async {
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
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.listSide, 0, AppSpacing.listSide, AppSpacing.sm),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: colors.surfaceContainer, borderRadius: AppRadii.cardRadius),
      child: Material(
        type: MaterialType.transparency,
        child: SettingsRow(
          icon: AppIcons.shuffle,
          leading: ShuffleKindIcon(
            // Off still shows the shuffle icon, muted; on is in primary.
            kind: kind == ShuffleKind.off ? ShuffleKind.random : kind,
            color: kind == ShuffleKind.off ? colors.onSurfaceVariant : colors.primary,
          ),
          title: title,
          subtitle: subtitle,
          // The row puts 12 before it; the design has 16 (`.srow` gap).
          trailing: Padding(
            padding: const EdgeInsetsDirectional.only(start: AppSpacing.xs),
            child: Icon(AppIcons.chevronRight, color: colors.onSurfaceVariant),
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}

/// One reorderable group; a song moves only inside its group (spec §4.17).
class _Group extends ConsumerWidget {
  const _Group({required this.entries});

  final List<QueueEntry> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(queueViewModelProvider.notifier);
    final deleteSongs = ref.watch(deleteSongsProvider);

    Future<void> withUndo(Future<QueueUndo> Function() change, String message) async {
      final undo = await change();
      if (context.mounted) {
        showAppSnackBar(context, message: message, onUndo: undo);
      }
    }

    return SliverReorderableList(
      itemCount: entries.length,
      onReorderItem: (from, to) {
        if (to == from) return;
        viewModel.move(entries[from], entries[to].queueIndex);
      },
      itemBuilder: (context, index) {
        final entry = entries[index];
        return QueueRow(
          key: ValueKey('${entry.queueIndex}-${entry.song.id}'),
          index: index,
          entry: entry,
          onTap: () => viewModel.playAt(entry),
          onRemove: () =>
              withUndo(() => viewModel.remove(entry), l10n.queueRemoved(shortSnackTitle(entry.song.title))),
          onPlayNext: () =>
              withUndo(() => viewModel.playNext(entry), l10n.queuePlaysNext(entry.song.title)),
          // The queue is not a song list of its own: the Undo floats (no place).
          onDelete: () => deleteSongs(context, [entry.song.id]),
        );
      },
    );
  }
}

class _EmptyQueue extends ConsumerWidget {
  const _EmptyQueue({required this.onShuffle, required this.onMoreLikeThis});

  static const double _hintFontSize = 12;
  static const double _hintLineHeight = 17;

  final VoidCallback onShuffle;
  final VoidCallback onMoreLikeThis;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isAiOn = ref.watch(aiEnabledProvider);
    final songCount = ref.watch(queueLibrarySongCountProvider).value;
    return EmptyState(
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
        if (isAiOn)
          PillButton(
            label: l10n.queuePlayMoreLikeThis,
            icon: AppIcons.autoAwesome,
            style: PillButtonStyle.outline,
            onPressed: onMoreLikeThis,
          ),
        Text(
          [
            if (songCount != null) l10n.shuffleEmptyQueueHint(songCount),
            if (isAiOn) l10n.shuffleEmptyQueueMoreLikeThisHint,
          ].join(' '),
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(
            // `.q-hint`: 12/17.
            height: _hintLineHeight / _hintFontSize,
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
