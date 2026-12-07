// The tag editor's rules for messy tags and typed values (design tonal-tageditor.js "helpers
// for messy names" and the year check). Pure, so they are unit tested.

/// Between artist names: ; / , ＆ & 、 × and "feat." / "ft." / "featuring".
final RegExp artistSeparators = RegExp(
  r'\s*(?:;|/|,|＆|&|、|×|\bfeat\.?(?=\s)|\bft\.?(?=\s)|\bfeaturing\b)\s*',
  caseSensitive: false,
);

/// Between genre names: the artist separators without "feat.".
final RegExp genreSeparators = RegExp(r'\s*(?:;|/|,|＆|&|、|×)\s*');

/// Video-site leftovers in a title: "(Official Video)", "[Lyrics]", "(Audio)", "(MV)" …
final RegExp titleJunk = RegExp(
  r'\s*[(\[](?:official\s+(?:music\s+)?video|official\s+audio|official\s+mv|lyrics?|lyric\s+video|audio|m/?v)[)\]]\s*',
  caseSensitive: false,
);

final RegExp _runOfSpaces = RegExp(r'\s{2,}');

/// The earliest year the editor accepts.
const int earliestYear = 1000;

/// How many years after this one the editor accepts (a release dated next year).
const int yearsAheadAccepted = 1;

/// A year is typed as exactly this many digits.
const int yearDigitCount = 4;

final RegExp _fourDigits = RegExp(r'^\d{4}$');

/// A track number and how many there are: "3" or "3/12".
final RegExp _trackNumber = RegExp(r'^(\d{1,4})(?:/(\d{1,4}))?$');

/// "3/": the second number is still to come.
final RegExp _halfTypedTrackNumber = RegExp(r'^\s*\d+/$');

/// The longest track number the editor takes ("1234/5678").
const int trackNumberMaxLength = 9;

List<String>? _splitBy(RegExp separators, String value) {
  final parts = [
    for (final part in value.split(separators))
      if (part.trim().isNotEmpty) part.trim(),
  ];
  return parts.length > 1 ? parts : null;
}

/// The names in one artist value, or null when it looks like one name.
List<String>? splitArtistNames(String value) => _splitBy(artistSeparators, value);

/// The names in one genre value, or null when it looks like one genre.
List<String>? splitGenreNames(String value) => _splitBy(genreSeparators, value);

/// The junk part of [title] and the title without it, or null when there is none.
({String junk, String cleanTitle})? titleCleanup(String title) {
  final match = titleJunk.firstMatch(title);
  if (match == null) return null;
  return (
    junk: match.group(0)!.trim(),
    cleanTitle: title.replaceFirst(titleJunk, ' ').replaceAll(_runOfSpaces, ' ').trim(),
  );
}

/// Whether [typed] is a year the editor saves: empty (no year), or 4 digits from
/// [earliestYear] to next year.
bool isAcceptedYear(String typed, DateTime now) {
  if (typed.isEmpty) return true;
  if (!_fourDigits.hasMatch(typed)) return false;
  final year = int.parse(typed);
  return year >= earliestYear && year <= now.year + yearsAheadAccepted;
}

/// Whether [typed] is a track number the editor saves: empty, "3" or "3/12". Not 0, and not more
/// than there are ("13/12").
bool isAcceptedTrackNumber(String typed) {
  final text = typed.trim();
  if (text.isEmpty) return true;
  final match = _trackNumber.firstMatch(text);
  if (match == null) return false;
  final number = int.parse(match.group(1)!);
  final total = match.group(2);
  return number >= 1 && (total == null || int.parse(total) >= number);
}

bool isHalfTypedTrackNumber(String typed) => _halfTypedTrackNumber.hasMatch(typed);
