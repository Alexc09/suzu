import 'package:music_player/core/l10n/app_localizations.dart';

import 'song_filter.dart';

/// Tempo words (spec §6.5): slow under 90 BPM, medium 90–129, fast 130 and
/// up. These cut-offs belong in `assets/config/tuning.json` next to the
/// energy ones; the screen report asks for that move.
const int slowTempoBelowBpm = 90;
const int fastTempoFromBpm = 130;

extension SongVoiceWords on SongVoice {
  String label(AppLocalizations l10n) => switch (this) {
    SongVoice.vocals => l10n.libraryFilterVocals,
    SongVoice.instrumental => l10n.libraryFilterInstrumental,
  };
}

extension SongMoodWords on SongMood {
  String label(AppLocalizations l10n) => switch (this) {
    SongMood.relaxed => l10n.libraryMoodRelaxed,
    SongMood.happy => l10n.libraryMoodHappy,
    SongMood.sad => l10n.libraryMoodSad,
    SongMood.aggressive => l10n.libraryMoodAggressive,
  };
}

extension SoundTagWords on SoundTag {
  String label(AppLocalizations l10n) => l10n.soundTagName(name);
}

extension InstrumentTagWords on InstrumentTag {
  String label(AppLocalizations l10n) => l10n.instrumentTagName(name);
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
    TempoPresetKind.slow => l10n.libraryTempoPresetUnder(slowTempoBelowBpm),
    TempoPresetKind.medium => l10n.libraryTempoPresetRange(
      slowTempoBelowBpm,
      fastTempoFromBpm - 1,
    ),
    TempoPresetKind.fast => l10n.libraryTempoPresetAndUp(fastTempoFromBpm),
  };
}

/// The presets that fit the library's tempo range.
List<TempoPreset> tempoPresets(BpmRange bounds) => [
  if (bounds.low < slowTempoBelowBpm)
    TempoPreset(
      TempoPresetKind.slow,
      BpmRange(bounds.low, slowTempoBelowBpm - 1),
    ),
  TempoPreset(
    TempoPresetKind.medium,
    const BpmRange(slowTempoBelowBpm, fastTempoFromBpm - 1),
  ),
  if (bounds.high >= fastTempoFromBpm)
    TempoPreset(TempoPresetKind.fast, BpmRange(fastTempoFromBpm, bounds.high)),
];

/// "Any tempo", "Under 90 BPM", "130 BPM and up" or "90–129 BPM".
String tempoRangeText(AppLocalizations l10n, BpmRange range, BpmRange bounds) {
  final fromLowest = range.low <= bounds.low;
  final toHighest = range.high >= bounds.high;
  if (fromLowest && toHighest) return l10n.libraryTempoAny;
  if (fromLowest) return l10n.libraryTempoUnder(range.high + 1);
  if (toHighest) return l10n.libraryTempoAndUp(range.low);
  return l10n.libraryTempoRange(range.low, range.high);
}
