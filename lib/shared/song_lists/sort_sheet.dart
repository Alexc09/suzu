import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../../core/glass/glass.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/option_rows.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/soft_buttons.dart';
import '../../data/logic/song_sort.dart';
import '../../data/queries/library_song.dart';
import 'filter_parts.dart';

/// The sort's name, hint and icon as the Sort sheet shows them.
extension SongSortKeyWords on SongSortKey {
  String label(AppLocalizations l10n) => switch (this) {
    SongSortKey.myOrder => l10n.playlistsSortMyOrder,
    SongSortKey.title => l10n.librarySortTitle,
    SongSortKey.artist => l10n.librarySortArtist,
    SongSortKey.album => l10n.librarySortAlbum,
    SongSortKey.dateAdded => l10n.librarySortDateAdded,
    SongSortKey.year => l10n.librarySortYear,
    SongSortKey.length => l10n.librarySortLength,
  };

  IconData get icon => switch (this) {
    SongSortKey.myOrder => AppIcons.dragIndicator,
    SongSortKey.title => AppIcons.sortByAlpha,
    SongSortKey.artist => AppIcons.person,
    SongSortKey.album => AppIcons.album,
    SongSortKey.dateAdded => AppIcons.schedule,
    SongSortKey.year => AppIcons.calendarMonth,
    SongSortKey.length => AppIcons.timer,
  };

  /// "A to Z"; null for an order with only one direction.
  String? directionName(AppLocalizations l10n, SortDirection direction) {
    final isAscending = direction == SortDirection.ascending;
    return switch (this) {
      SongSortKey.myOrder => null,
      SongSortKey.title ||
      SongSortKey.artist ||
      SongSortKey.album => isAscending ? l10n.librarySortAToZ : l10n.librarySortZToA,
      SongSortKey.dateAdded ||
      SongSortKey.year => isAscending ? l10n.librarySortOldestFirst : l10n.librarySortNewestFirst,
      SongSortKey.length =>
        isAscending ? l10n.librarySortShortestFirst : l10n.librarySortLongestFirst,
    };
  }
}

/// A list that can be sorted: what the Sort button and its sheet work on.
@immutable
class SongSortScope {
  const SongSortScope({
    required this.songs,
    required this.choice,
    required this.onChanged,
    this.keys = SongSortKey.withoutMyOrder,
  });

  final ProviderListenable<AsyncValue<List<LibrarySong>>> songs;
  final ProviderListenable<SongSortChoice> choice;
  final ValueChanged<SongSortChoice> onChanged;

  /// The ways to sort, in the sheet's order.
  final List<SongSortKey> keys;
}

/// The Sort button above the list of [scope].
class SongSortButton extends ConsumerWidget {
  const SongSortButton({super.key, required this.scope, this.beforeOpening});

  final SongSortScope scope;
  final VoidCallback? beforeOpening;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final choice = ref.watch(scope.choice);
    return SoftSortButton(
      name: choice.key.label(l10n),
      order: choice.key.directionName(l10n, choice.direction),
      onPressed: () {
        beforeOpening?.call();
        showSortSheet(context, scope);
      },
    );
  }
}

Future<void> showSortSheet(BuildContext context, SongSortScope scope) => showAppBottomSheet<void>(
  context: context,
  builder: (_) => SortSheet(scope: scope),
);

/// "Sort songs" (spec §4.28): radio rows for what to sort by, an Order
/// switch, and Done. Changes apply at once.
class SortSheet extends ConsumerWidget {
  const SortSheet({super.key, required this.scope});

  final SongSortScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final choice = ref.watch(scope.choice);
    final songs = ref.watch(scope.songs).value ?? const [];
    final withYear = songs.where((s) => (s.year ?? 0) > 0).length;
    void sortBy(SongSortKey key) {
      if (key != choice.key) scope.onChanged(choice.sortedBy(key));
    }

    String hint(SongSortKey key) => switch (key) {
      SongSortKey.myOrder => l10n.playlistsSortMyOrderHint,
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
      footer: PillButton(label: l10n.libraryDone, onPressed: () => Navigator.of(context).pop()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RadioGroup<SongSortKey>(
            groupValue: choice.key,
            onChanged: (key) {
              if (key != null) sortBy(key);
            },
            child: OptionList(
              children: [
                for (final key in scope.keys)
                  OptionRadioRow<SongSortKey>(
                    value: key,
                    icon: key.icon,
                    isPicked: key == choice.key,
                    title: key.label(l10n),
                    subtitle: hint(key),
                    onPicked: sortBy,
                  ),
              ],
            ),
          ),
          if (choice.key != SongSortKey.myOrder) ...[
            SheetGroupLabel(l10n.librarySortOrder),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
              child: GlassChoice<SortDirection>(
                semanticLabel: l10n.librarySortOrder,
                options: [
                  for (final direction in SortDirection.values)
                    (direction, choice.key.directionName(l10n, direction)!),
                ],
                picked: choice.direction,
                onPicked: (direction) => scope.onChanged(SongSortChoice(choice.key, direction)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
