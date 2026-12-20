import 'lyrics_config.dart';
import 'title_parts.dart';

/// One way to read a title.
typedef TitleReading = ({
  TitleParts parts,

  /// What this reading cuts in two, folded. It may as well be one whole name ("Stand by Me" is no
  /// song "Stand" of an artist "Me"), so the reading counts only while no record has that name.
  Set<String> uncutNames,

  /// How many of its searches are worth sending; null for all.
  int? maxSearches,
});

/// The ways to read [title], best first. [tagged] holds the names in the song's artist tag.
List<TitleReading> readingsOf(
  String title,
  LyricsTitlesConfig config, {
  String folder = '',
  Set<String> tagged = const {},
}) {
  final parts = splitTitle(title, config, folder: folder);
  final uncut = splitTitle(title, config, folder: folder, cutsAtContextWords: false);
  final isCut = uncut.parts.length != parts.parts.length;
  final withNoiseNames = splitTitle(title, config, folder: folder, keepsNoiseNames: true);
  final byline = _bylineReading(title, uncut, config, folder: folder, tagged: tagged);
  return [
    // With the artist in the tag, "by" and the same artist can only be a byline.
    if (byline != null && tagged.isNotEmpty) (parts: byline, uncutNames: {}, maxSearches: null),
    if (isCut) (parts: uncut, uncutNames: {}, maxSearches: 1),
    (
      parts: parts,
      uncutNames: {
        if (isCut)
          for (final part in uncut.names)
            if (!parts.names.any((other) => other.text == part.text)) ...part.names,
      },
      maxSearches: byline == null ? null : 1,
    ),
    if (byline != null && tagged.isEmpty)
      (parts: byline, uncutNames: uncut.names.single.names, maxSearches: null),
    if (parts.names.length == 1 && withNoiseNames.names.length == 2)
      (parts: withNoiseNames, uncutNames: {}, maxSearches: 1),
  ];
}

/// "Song by Artist", or null when the title has no such form or the artist tag says otherwise.
TitleParts? _bylineReading(
  String title,
  TitleParts uncut,
  LyricsTitlesConfig config, {
  required String folder,
  required Set<String> tagged,
}) {
  if (uncut.names.length != 1 || !_byline.hasMatch(uncut.names.single.text)) return null;
  final cut = splitTitle(title.replaceFirst(_byline, ' | '), config, folder: folder);
  // "Side by Side" is never a song "Side" of an artist "Side".
  if (cut.names.length != 2 || nameKey(cut.names.first.text) == nameKey(cut.names.last.text)) {
    return null;
  }
  return tagged.isEmpty || isSameArtist(cut.names.last.names, tagged, config) ? cut : null;
}

final _byline = RegExp(r'\sby\s+(?=\S)', caseSensitive: false);
