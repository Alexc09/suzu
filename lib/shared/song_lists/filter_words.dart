import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/data/config/tuning.dart';

import '../../data/logic/song_filter.dart';

extension SongVoiceWords on SongVoice {
  String label(AppLocalizations l10n) => switch (this) {
    SongVoice.vocals => l10n.libraryFilterVocals,
    SongVoice.instrumental => l10n.libraryFilterInstrumental,
  };
}

extension SongMoodWords on SongMood {
  String label(AppLocalizations l10n) => l10n.moodName(name);
}

extension InstrumentTagWords on InstrumentTag {
  String label(AppLocalizations l10n) => l10n.instrumentTagName(name);
}

/// "1 star or more" … "4 stars or more", "5 stars".
String starsOrMoreText(AppLocalizations l10n, int stars) =>
    stars >= filterMaxStars ? l10n.libraryFilterFiveStars : l10n.libraryFilterStars(stars);

extension AddedYearWords on AddedYear {
  /// "This year", "Last year", "2021" or "2019 and older".
  String label(AppLocalizations l10n, {required int thisYear}) => andOlder
      ? l10n.libraryFilterYearAndOlder('$year')
      : year == thisYear
      ? l10n.libraryFilterThisYear
      : year == thisYear - 1
      ? l10n.libraryFilterLastYear
      : '$year';

  /// [label] on its own above the list: "Added this year", "Added 2021".
  String chipLabel(AppLocalizations l10n, {required int thisYear}) => andOlder
      ? l10n.libraryFilterAddedYearAndOlder('$year')
      : year == thisYear
      ? l10n.libraryFilterAddedThisYear
      : year == thisYear - 1
      ? l10n.libraryFilterAddedLastYear
      : l10n.libraryFilterAddedYear('$year');
}

enum TempoPresetKind { slow, medium, fast }

/// A tempo preset chip with its range inside the library's [bounds].
class TempoPreset {
  const TempoPreset(this.kind, this.range);
  final TempoPresetKind kind;
  final BpmRange range;

  String name(AppLocalizations l10n) => switch (kind) {
    TempoPresetKind.slow => l10n.libraryTempoSlow,
    TempoPresetKind.medium => l10n.libraryTempoMedium,
    TempoPresetKind.fast => l10n.libraryTempoFast,
  };

  /// "under 90", "90–129", "130 and up".
  String rangeText(AppLocalizations l10n) => switch (kind) {
    TempoPresetKind.slow => l10n.libraryTempoPresetUnder(range.high + 1),
    TempoPresetKind.medium => l10n.libraryTempoPresetRange(range.low, range.high),
    TempoPresetKind.fast => l10n.libraryTempoPresetAndUp(range.low),
  };
}

/// The presets that fit the library's tempo range (spec §6.5). The cut-offs
/// are the song-info tempo words' (tuning.json `songTags.tempoMediumFromBpm`
/// and `tempoFastFromBpm`; 90 and 130 by default), so a song the filter calls
/// slow also reads "slow" in Song info.
List<TempoPreset> tempoPresets(BpmRange bounds, SongTagTuning tuning) {
  final mediumFromBpm = tuning.tempoMediumFromBpm.ceil();
  final fastFromBpm = tuning.tempoFastFromBpm.ceil();
  return [
    if (bounds.low < mediumFromBpm)
      TempoPreset(TempoPresetKind.slow, BpmRange(bounds.low, mediumFromBpm - 1)),
    TempoPreset(TempoPresetKind.medium, BpmRange(mediumFromBpm, fastFromBpm - 1)),
    if (bounds.high >= fastFromBpm)
      TempoPreset(TempoPresetKind.fast, BpmRange(fastFromBpm, bounds.high)),
  ];
}

/// "Any tempo", "Under 90 BPM", "130 BPM and up" or "90–129 BPM".
String tempoRangeText(AppLocalizations l10n, BpmRange range, BpmRange bounds) {
  final fromLowest = range.low <= bounds.low;
  final toHighest = range.high >= bounds.high;
  if (fromLowest && toHighest) return l10n.libraryTempoAny;
  if (fromLowest) return l10n.libraryTempoUnder(range.high + 1);
  if (toHighest) return l10n.libraryTempoAndUp(range.low);
  return l10n.libraryTempoRange(range.low, range.high);
}
