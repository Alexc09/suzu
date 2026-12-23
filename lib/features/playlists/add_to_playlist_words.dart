import 'package:flutter/widgets.dart';

import '../../core/l10n/app_localizations.dart';
import 'add_to_playlist_view_model.dart';
import 'add_to_playlist_writer.dart';

/// The sheet's button: what it will do with the ticks.
String addToPlaylistButton(AppLocalizations l10n, AddToPlaylistState state) {
  final adds = state.addTo.length;
  final takesOut = state.takeOutOf.length;
  if (adds > 0 && takesOut > 0) return l10n.addToPlaylistSaveChanges;
  if (takesOut > 0) return l10n.addToPlaylistRemoveFrom(takesOut);
  return adds > 0 ? l10n.addToPlaylistAddTo(adds) : l10n.addToPlaylistPick;
}

/// The message after a save: "Added to “Road trip” · Removed from Favourites". [state] is the sheet
/// as it was when [changes] were saved.
String addToPlaylistMessage(
  AppLocalizations l10n,
  PlaylistChanges changes,
  AddToPlaylistState state,
) {
  final names = {for (final p in state.playlists) p.id: p.name};
  String nameOf(AddTarget target) =>
      target == null ? l10n.playlistsFavourites : l10n.addToPlaylistQuoted(names[target] ?? '');
  final newName = changes.newPlaylistName;
  final addedTo = [
    if (newName != null) l10n.addToPlaylistQuoted(newName),
    for (final target in changes.addTo) nameOf(target),
  ];
  final takenOutOf = [for (final target in changes.takeOutOf) nameOf(target)];
  final total = changes.songIds.length;
  final alreadyIn = addedTo.length == 1 && newName == null
      ? state.inCountOf(changes.addTo.single)
      : 0;
  // Several lists that get different numbers of songs: no one number is true for all.
  final isUneven = addedTo.length > 1 && changes.addTo.any((t) => state.inCountOf(t) > 0);
  final added = addedTo.isEmpty
      ? null
      : total == 1 || isUneven
      ? l10n.addToPlaylistAdded(_where(l10n, addedTo))
      : alreadyIn > 0
      ? l10n.addManyAddedSomeIn(total - alreadyIn, _where(l10n, addedTo), alreadyIn)
      : l10n.addManyAdded(total, _where(l10n, addedTo));
  final removed = takenOutOf.isEmpty ? null : l10n.addToPlaylistRemoved(_where(l10n, takenOutOf));
  if (added != null && removed != null) return l10n.libraryJoined(added, removed);
  return added ?? removed ?? (throw ArgumentError('no changes to word'));
}

/// One or two names, else how many.
String _where(AppLocalizations l10n, List<String> names) => switch (names) {
  [final name] => name,
  [final first, final second] => l10n.addToPlaylistTwo(first, second),
  _ => l10n.addToPlaylistCount(names.length),
};

/// The sheet's second line: one title, two, or two "and 3 more".
String addToPlaylistSubtitle(AppLocalizations l10n, List<String> titles) => switch (titles) {
  [final title] => title,
  [final first, final second] => l10n.addManyNamesTwo(first, second),
  _ => l10n.addManyNamesMore(
    addManyShortTitle(titles[0]),
    addManyShortTitle(titles[1]),
    titles.length - 2,
  ),
};

/// The longest song title the subtitle names before "…". Two long titles cut by the subtitle's
/// own two-line limit lost "and N more" (design review B06); 24 + 24 characters and the count fit
/// in two lines at 412 dp, also at text size 1.3.
const int addManyTitleMaxChars = 24;

/// [title] cut to [addManyTitleMaxChars] characters with "…" when longer.
String addManyShortTitle(String title) {
  final characters = title.characters;
  if (characters.length <= addManyTitleMaxChars) return title;
  return '${characters.take(addManyTitleMaxChars - 1).toString().trimRight()}…';
}
