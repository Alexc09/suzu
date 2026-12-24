import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/navigation/list_place.dart';
import '../../core/shuffle/list_source.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/chords/library_progressions_repository.dart';
import '../../data/chords/own_progressions_repository.dart';
import '../../shared/song_lists/progression_words.dart';
import 'library_providers.dart';
import 'song_list_page.dart';

/// The songs that have the chord progression with this [id] (`KnownProgression.name`), as the page "Chord
/// progressions" counts them. It follows the progression: a new name, other steps, a delete and its Undo.
class ProgressionSongsPage extends ConsumerStatefulWidget {
  const ProgressionSongsPage(this.id, {super.key});

  final String id;

  @override
  ConsumerState<ProgressionSongsPage> createState() => _ProgressionSongsPageState();
}

class _ProgressionSongsPageState extends ConsumerState<ProgressionSongsPage> {
  /// As it was before the user deleted the progression.
  ({String title, String? detail})? _lastHeading;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final id = widget.id;
    final all = ref.watch(allProgressionsProvider);
    // While the user's own ones load, each of them looks deleted.
    final isDeleted =
        ref.watch(ownProgressionsProvider.select((own) => own.hasValue)) &&
        isDeletedProgression(id, all);
    final heading = isDeleted
        ? _lastHeading ?? progressionHeading(l10n, id, all)
        : progressionHeading(l10n, id, all);
    if (!isDeleted) _lastHeading = heading;
    return SongListView(
      title: heading.title,
      subtitleOf: (count) => switch ((heading.detail, count)) {
        (final detail, 0) => detail,
        (null, _) => l10n.songCount(count),
        (final detail?, _) => l10n.progressionSongsLine(detail, l10n.songCount(count)),
      },
      songIds: isDeleted ? const AsyncData([]) : ref.watch(progressionSongIdsProvider(id)),
      listKey: (ListSource.progression, id),
      source: ListSource.progression,
      sourceKey: id,
      empty: _empty(l10n, isDeleted: isDeleted),
      onRetry: () => ref
        ..invalidate(ownProgressionsProvider)
        ..invalidate(libraryProgressionsProvider),
    );
  }

  Widget _empty(AppLocalizations l10n, {required bool isDeleted}) {
    if (isDeleted) return EmptyState(icon: AppIcons.delete, title: l10n.progressionSongsDeleted);
    final library = ref.watch(libraryProgressionsProvider).value;
    final waitMessage = library == null || library.isCounted(widget.id)
        ? null
        : progressionsWaitMessage(
            l10n,
            library.waitingSongIds.length,
            hasFailed: ref.watch(hasProgressionsFailedProvider),
          );
    return EmptyState(
      icon: AppIcons.libraryMusic,
      title: waitMessage == null ? l10n.progressionSongsNone : l10n.progressionSongsNotYet,
      message: waitMessage,
    );
  }
}

/// The page with the songs of the chord progression [id]. Every way to open one goes through this: the route
/// carries its [ListPlace].
MaterialPageRoute<void> progressionSongsRoute(String id) => MaterialPageRoute<void>(
  settings: RouteSettings(arguments: ListPlace(ListSource.progression, id)),
  builder: (_) => ProgressionSongsPage(id),
);
