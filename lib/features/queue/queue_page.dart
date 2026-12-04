import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/settings/ai_enabled.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/providers.dart';
import 'queue_host.dart';
import 'queue_now_playing_card.dart';
import 'queue_row.dart';
import 'queue_view_model.dart';

/// The Queue page, opened from the bottom (spec §4.17): the song that plays, smart shuffle, the
/// songs the user added and Up next. Reorder by dragging, swipe left to remove, ⋮ › Play next.
class QueuePage extends ConsumerWidget {
  const QueuePage({super.key});

  static Route<void> route() => MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => const QueuePage(),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(queueViewModelProvider);
    final session = ref.watch(queueSessionProvider);
    final viewModel = ref.read(queueViewModelProvider.notifier);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: AppSizes.topBarHeight,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: l10n.queueClose,
          icon: const Icon(AppIcons.keyboardArrowDown),
        ),
        title: Text(l10n.queueTitle),
        titleTextStyle: context.appText.pageBarTitle.copyWith(
          color: context.colors.onSurface,
        ),
      ),
      body: state == null
          ? const SingleChildScrollView(child: ListSkeleton())
          : CustomScrollView(
              slivers: [
                if (state.current != null)
                  SliverToBoxAdapter(
                    child: QueueNowPlayingCard(
                      song: state.current!,
                      isPlaying: state.isPlaying,
                      listName: session.listName,
                    ),
                  ),
                SliverToBoxAdapter(
                  child: SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.textSide,
                    ),
                    title: Text(l10n.queueSmartShuffle),
                    subtitle: Text(l10n.queueSmartShuffleDetail),
                    value: session.isShuffleOn,
                    onChanged: viewModel.setShuffle,
                  ),
                ),
                if (state.isEmpty)
                  SliverToBoxAdapter(
                    child: _EmptyQueue(
                      onSmartShuffle: () =>
                          viewModel.shuffleWholeLibrary(l10n.navLibrary),
                      onMoreLikeThis: viewModel.playMoreLikeThis,
                    ),
                  )
                else ...[
                  if (state.addedByYou.isNotEmpty) ...[
                    SliverToBoxAdapter(
                      child: SectionHeader(
                        title: l10n.queueAddedByYou,
                        trailing: l10n.songCount(state.addedByYou.length),
                      ),
                    ),
                    _Group(entries: state.addedByYou),
                  ],
                  SliverToBoxAdapter(
                    child: SectionHeader(
                      title:
                          state.addedByYou.isEmpty || session.listName == null
                          ? l10n.queueUpNext
                          : l10n.queueThenFrom(session.listName!),
                      trailing: l10n.songCount(
                        state.upNext.length + state.hiddenUpNextCount,
                      ),
                    ),
                  ),
                  _Group(entries: state.upNext),
                  if (state.hiddenUpNextCount > 0)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: PillButton(
                          label: l10n.queueShowMore(
                            state.hiddenUpNextCount,
                            ref.watch(tuningProvider).queue.pageSize,
                          ),
                          style: PillButtonStyle.outline,
                          onPressed: viewModel.showMore,
                        ),
                      ),
                    ),
                ],
                SliverToBoxAdapter(
                  child: SizedBox(
                    height:
                        MediaQuery.paddingOf(context).bottom + AppSpacing.xl,
                  ),
                ),
              ],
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

    Future<void> withUndo(
      Future<QueueUndo> Function() change,
      String message,
    ) async {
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
          onRemove: () => withUndo(
            () => viewModel.remove(entry),
            l10n.queueRemoved(entry.song.title),
          ),
          onPlayNext: () =>
              withUndo(() => viewModel.playNext(entry), l10n.queuePlaysNext),
        );
      },
    );
  }
}

class _EmptyQueue extends ConsumerWidget {
  const _EmptyQueue({
    required this.onSmartShuffle,
    required this.onMoreLikeThis,
  });

  final VoidCallback onSmartShuffle;
  final VoidCallback onMoreLikeThis;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return EmptyState(
      icon: AppIcons.queueMusic,
      title: l10n.queueEmptyTitle,
      message: l10n.queueEmptyMessage,
      actions: [
        PillButton(
          label: l10n.appQueueTurnOnSmartShuffle,
          icon: AppIcons.shuffle,
          style: PillButtonStyle.tonal,
          onPressed: onSmartShuffle,
        ),
        if (ref.watch(aiEnabledProvider))
          PillButton(
            label: l10n.queuePlayMoreLikeThis,
            icon: AppIcons.autoAwesome,
            style: PillButtonStyle.outline,
            onPressed: onMoreLikeThis,
          ),
        Text(
          l10n.appQueueSmartShuffleHint,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
