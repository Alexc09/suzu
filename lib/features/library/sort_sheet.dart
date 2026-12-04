import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/core/widgets/pill_button.dart';

import 'library_providers.dart';
import 'song_sort.dart';
import 'songs_tab_view_model.dart';

/// The sort's name, hint and icon as the Sort sheet shows them.
extension SongSortKeyWords on SongSortKey {
  String label(AppLocalizations l10n) => switch (this) {
    SongSortKey.title => l10n.librarySortTitle,
    SongSortKey.artist => l10n.librarySortArtist,
    SongSortKey.album => l10n.librarySortAlbum,
    SongSortKey.dateAdded => l10n.librarySortDateAdded,
    SongSortKey.year => l10n.librarySortYear,
    SongSortKey.length => l10n.librarySortLength,
  };

  IconData get icon => switch (this) {
    SongSortKey.title => AppIcons.sortByAlpha,
    SongSortKey.artist => AppIcons.person,
    SongSortKey.album => AppIcons.album,
    SongSortKey.dateAdded => AppIcons.schedule,
    SongSortKey.year => AppIcons.calendarMonth,
    SongSortKey.length => AppIcons.timer,
  };

  /// [ascending] true gives the first of the two order words.
  String directionName(AppLocalizations l10n, SortDirection direction) {
    final isAscending = direction == SortDirection.ascending;
    return switch (this) {
      SongSortKey.title || SongSortKey.artist || SongSortKey.album =>
        isAscending ? l10n.librarySortAToZ : l10n.librarySortZToA,
      SongSortKey.dateAdded || SongSortKey.year =>
        isAscending ? l10n.librarySortOldestFirst : l10n.librarySortNewestFirst,
      SongSortKey.length =>
        isAscending
            ? l10n.librarySortShortestFirst
            : l10n.librarySortLongestFirst,
    };
  }
}

/// "Title · A to Z".
String sortChoiceLabel(AppLocalizations l10n, SongSortChoice choice) =>
    l10n.librarySortChoice(
      choice.key.label(l10n),
      choice.key.directionName(l10n, choice.direction),
    );

Future<void> showSortSheet(BuildContext context) => showAppBottomSheet<void>(
  context: context,
  builder: (_) => const SortSheet(),
);

/// "Sort songs" (spec §4.28): radio rows for what to sort by, an Order
/// switch, and Done. Changes apply at once.
class SortSheet extends ConsumerWidget {
  const SortSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final choice = ref.watch(songSortProvider);
    final songs = ref.watch(librarySongsProvider).value ?? const [];
    final withYear = songs.where((s) => (s.year ?? 0) > 0).length;
    final notifier = ref.read(songSortProvider.notifier);

    String hint(SongSortKey key) => switch (key) {
      SongSortKey.title => l10n.librarySortTitleHint,
      SongSortKey.artist => l10n.librarySortArtistHint,
      SongSortKey.album => l10n.librarySortAlbumHint,
      SongSortKey.dateAdded => l10n.librarySortDateAddedHint,
      SongSortKey.year => l10n.librarySortYearHint(withYear, songs.length),
      SongSortKey.length => l10n.librarySortLengthHint,
    };

    return BottomSheetFrame(
      title: l10n.librarySortSheetTitle,
      subtitle: l10n.songCount(songs.length),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RadioGroup<SongSortKey>(
            groupValue: choice.key,
            onChanged: (key) {
              if (key != null) notifier.sortBy(key);
            },
            child: Column(
              children: [
                for (final key in SongSortKey.values)
                  RadioListTile<SongSortKey>(
                    value: key,
                    controlAffinity: ListTileControlAffinity.trailing,
                    secondary: Icon(
                      key.icon,
                      color: context.colors.onSurfaceVariant,
                    ),
                    title: Text(key.label(l10n)),
                    subtitle: Text(hint(key)),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.sm,
            ),
            child: Semantics(
              header: true,
              child: Text(
                l10n.librarySortOrder,
                style: context.appText.groupLabel.copyWith(
                  color: context.colors.primary,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: SegmentedButton<SortDirection>(
              segments: [
                for (final direction in SortDirection.values)
                  ButtonSegment(
                    value: direction,
                    label: Text(choice.key.directionName(l10n, direction)),
                  ),
              ],
              selected: {choice.direction},
              onSelectionChanged: (picked) =>
                  notifier.setDirection(picked.single),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.xl,
              AppSpacing.xl,
              0,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: PillButton(
                label: l10n.libraryDone,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
