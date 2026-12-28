import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/artist_name.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/shuffle/list_source.dart';
import '../../data/chords/known_progressions.dart';
import '../../data/chords/own_progressions_repository.dart' show allProgressionsProvider;
import '../../data/music_map/map_kind.dart';
import '../../data/providers.dart';
import '../../features/music_map/map_kind_names.dart';
import '../../features/player_bar/player_controller.dart';
import '../../features/search/search_block_words.dart';
import '../../features/styles/label_page.dart' show labelKindOf;
import '../../features/styles/label_row.dart' show labelName;
import '../../features/styles/styles_state.dart' show LabelKey;
import '../../shared/song_lists/progression_words.dart';

/// A list name that the app itself words. [own] is the part that is not the app's: what was searched
/// for, or a style.
typedef _Wording = String Function(AppLocalizations l10n, String own);

/// The name of [session]'s list in the language of [l10n]. A list's name is kept as it was shown when
/// the list started, so after a change of language "Playing from" would keep the old one. Null when it
/// needs no other name: a name that is not the app's (a playlist, an album), or one in [l10n] already.
String? playingListNameIn(
  AppLocalizations l10n,
  PlaybackSession session,
  List<KnownProgression> progressions,
) {
  final shown = session.listName;
  if (shown == null) return null;
  final wordings = _wordingsOf(session, progressions);
  String? nameFrom(AppLocalizations old) {
    for (final wording in wordings) {
      final own = _ownPartOf(shown, wording(old, _mark));
      if (own != null) return wording(l10n, own);
    }
    return null;
  }

  // Nearly always so: the other languages' texts are made only when they are needed.
  if (wordings.isEmpty || nameFrom(l10n) != null) return null;
  for (final locale in AppLocalizations.supportedLocales) {
    if (locale.toLanguageTag() == l10n.localeName) continue;
    final name = nameFrom(lookupAppLocalizations(locale));
    if (name != null) return name == shown ? null : name;
  }
  return null;
}

/// Stands for the part that is not the app's.
const _mark = '\u0000';

/// What stands in [shown] where [worded] has [_mark] ("" when it has none), or null when [shown] is not
/// worded so.
String? _ownPartOf(String shown, String worded) {
  final parts = worded.split(_mark);
  if (parts.length != 2) return shown == worded ? '' : null;
  final [before, after] = parts;
  final isWordedSo =
      shown.length > before.length + after.length &&
      shown.startsWith(before) &&
      shown.endsWith(after);
  return isWordedSo ? shown.substring(before.length, shown.length - after.length) : null;
}

List<_Wording> _wordingsOf(PlaybackSession session, List<KnownProgression> progressions) {
  final PlaybackSession(:source, :listKey) = session;
  if (listKey != null) {
    final labelKind = labelKindOf(source);
    if (labelKind != null) return [(l10n, _) => labelName(l10n, LabelKey(labelKind, listKey))];
  }
  return switch (source) {
    ListSource.library => [
      if (session.isWholeLibrary) (l10n, _) => l10n.shuffleScopeWholeLibrary,
      (l10n, _) => l10n.navLibrary,
    ],
    ListSource.favourites => [(l10n, _) => l10n.playlistsFavourites],
    ListSource.recentlyPlayed => [(l10n, _) => l10n.homeRecentlyPlayed],
    ListSource.mostPlayed => [(l10n, _) => l10n.homeMostPlayed],
    ListSource.artist => [(l10n, _) => l10n.unknownArtist],
    ListSource.folder => [(l10n, _) => l10n.libraryMusicRoot],
    ListSource.search => [
      (l10n, _) => l10n.navSearch,
      (l10n, query) => l10n.searchPlayingFrom(query, const []),
    ],
    ListSource.mix => [
      (l10n, _) => l10n.mixMoodCalm,
      (l10n, _) => l10n.mixMoodEnergetic,
      (l10n, style) => l10n.mixMoodWithStyle(l10n.mixMoodCalm, style),
      (l10n, style) => l10n.mixMoodWithStyle(l10n.mixMoodEnergetic, style),
    ],
    ListSource.mapKind when listKey != null && MapKind(listKey).isKnown => [
      (l10n, _) => l10n.mapKindPlayingFrom(mapKindName(l10n, MapKind(listKey))),
    ],
    ListSource.mapWalk => [(l10n, _) => l10n.mapWalkPlayingFrom],
    ListSource.progression when progressions.any((known) => known.name == listKey) => [
      (l10n, _) => progressionHeading(l10n, listKey!, progressions).title,
    ],
    ListSource.other => [
      (l10n, _) => l10n.navLibrary,
      (l10n, _) => l10n.navSearch,
      (l10n, _) => l10n.navPlaylists,
      (l10n, _) => l10n.chordProgression,
      (l10n, _) => l10n.memoriesTitle,
      (l10n, _) => l10n.yourNotesTitle,
      (l10n, _) => l10n.openedFileListName,
      (l10n, _) => l10n.mapKindPlayingFrom(l10n.mapListFailed),
      (l10n, _) => l10n.mapKindPlayingFrom(l10n.mapListNotYet),
    ],
    _ => const [],
  };
}

/// Gives the list that plays its name in the language the app shows now: at the start, once the saved
/// queue is back, and after each change of language.
Future<void> wordPlayingListIn(WidgetRef ref, AppLocalizations l10n) async {
  final controller = ref.read(playerControllerProvider.notifier);
  await controller.restored;
  if (!ref.context.mounted) return;
  final session = ref.read(playerControllerProvider);
  if (session.source == ListSource.artist && !await _isUnknownArtist(ref, session)) return;
  if (!ref.context.mounted || ref.read(playerControllerProvider) != session) return;
  final name = playingListNameIn(l10n, session, ref.read(allProgressionsProvider));
  if (name != null) controller.renameList(name);
}

/// Whether [session] plays the songs without an artist. An artist's tag can be the same words in
/// another language ("Artiste inconnu"): that name stays as it is.
Future<bool> _isUnknownArtist(WidgetRef ref, PlaybackSession session) async {
  final songs = await ref.read(libraryRepositoryProvider).songsByIds(session.listSongIds.take(1));
  return songs.isNotEmpty && isUnknownArtist(songs.first.artist);
}
