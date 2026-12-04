import 'dart:convert';

import '../config/tuning.dart';
import '../database/enums.dart';

/// Sound tags: three separate yes/no tags (user decision, 2026-12-04). A song
/// can have none, one or several. Names are stored in fixes: renaming one
/// needs a migration.
enum SoundTag { party, acoustic, electronic }

/// Instrument tags (user decision, 2026-12-04). Names are stored in fixes:
/// renaming one needs a migration.
enum InstrumentTag { piano, synth, drums, guitar, violin }

/// Which Jamendo instrument label counts as which tag. Every guitar kind is
/// Guitar; the other 31 labels show no tag.
const Map<String, InstrumentTag> instrumentTagByJamendoLabel = {
  'piano': InstrumentTag.piano,
  'synthesizer': InstrumentTag.synth,
  'drums': InstrumentTag.drums,
  'guitar': InstrumentTag.guitar,
  'electricguitar': InstrumentTag.guitar,
  'acousticguitar': InstrumentTag.guitar,
  'classicalguitar': InstrumentTag.guitar,
  'violin': InstrumentTag.violin,
};

/// The AI's raw Sound and Instrument scores of one song. All null when the
/// tags file had none (then the song shows no Sound or Instrument tag).
class SoundInstrumentScores {
  const SoundInstrumentScores({
    this.party,
    this.acoustic,
    this.electronic,
    this.instrumentScoresJson,
  });

  /// No scores at all.
  static const SoundInstrumentScores none = SoundInstrumentScores();

  final double? party;
  final double? acoustic;
  final double? electronic;

  /// The 40 Jamendo scores as stored (`{"piano": 0.971, …}`). Kept as text
  /// so decoding happens with the rules, in the background isolate.
  final String? instrumentScoresJson;

  double? scoreOf(SoundTag tag) => switch (tag) {
    SoundTag.party => party,
    SoundTag.acoustic => acoustic,
    SoundTag.electronic => electronic,
  };

  /// The instrument scores by Jamendo label; empty when there are none.
  Map<String, double> instrumentScores() =>
      decodeInstrumentScores(instrumentScoresJson);
}

/// Encodes instrument scores for the `instrumentScoresJson` column.
String encodeInstrumentScores(Map<String, double> scores) => jsonEncode(scores);

/// Decodes the `instrumentScoresJson` column. The importer writes it, so a
/// bad value is a bug; it reads as "no scores" rather than breaking every
/// list that shows tags, and entries that are not numbers are left out.
Map<String, double> decodeInstrumentScores(String? json) {
  if (json == null) return const {};
  final Object? decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException {
    assert(false, 'instrumentScoresJson is not JSON: $json');
    return const {};
  }
  if (decoded is! Map<String, Object?>) return const {};
  return {
    for (final MapEntry(:key, :value) in decoded.entries)
      if (value is num) key: value.toDouble(),
  };
}

/// Sound tags the AI gives: each tag whose score is at least
/// `soundMinScore`.
Set<SoundTag> aiSoundTags(SoundInstrumentScores scores, LabelTuning tuning) => {
  for (final tag in SoundTag.values)
    if ((scores.scoreOf(tag) ?? double.negativeInfinity) >=
        tuning.soundMinScore)
      tag,
};

/// Instrument tags the AI gives: a tag shows when its Jamendo label is among
/// the song's `instrumentTopRank` highest scores (all 40 labels compete) and
/// scores at least `instrumentMinScore`. Two guitar kinds in the top give
/// Guitar once. Equal scores rank by label name, so the result never depends
/// on map order.
Set<InstrumentTag> aiInstrumentTags(
  Map<String, double> instrumentScores,
  LabelTuning tuning,
) {
  final ranked = instrumentScores.entries.toList()
    ..sort((a, b) {
      final byScore = b.value.compareTo(a.value);
      return byScore != 0 ? byScore : a.key.compareTo(b.key);
    });
  return {
    for (final MapEntry(key: label, value: score) in ranked.take(
      tuning.instrumentTopRank,
    ))
      if (score >= tuning.instrumentMinScore)
        ?instrumentTagByJamendoLabel[label],
  };
}

/// A user fix of a Sound or Instrument tag. [value] is the tag's name
/// (`party`, `violin`); [songId] is null for "Hide this label".
class TagFamilyFix {
  const TagFamilyFix({
    required this.songId,
    required this.family,
    required this.action,
    required this.value,
  });

  final int? songId;
  final TagFamily family;
  final LabelFixAction action;
  final String? value;
}

/// One song's Sound and Instrument tags while fixes are applied.
class SongFamilyTags {
  SongFamilyTags(this.sounds, this.instruments);

  /// The AI's tags for [scores].
  factory SongFamilyTags.fromScores(
    SoundInstrumentScores scores,
    LabelTuning tuning,
  ) => SongFamilyTags(
    aiSoundTags(scores, tuning),
    aiInstrumentTags(scores.instrumentScores(), tuning),
  );

  final Set<SoundTag> sounds;
  final Set<InstrumentTag> instruments;

  /// "Not Party" removes, picking a tag adds, "don't tag" clears the family.
  /// A fix naming an unknown tag changes nothing.
  void apply(TagFamilyFix fix) {
    switch (fix.family) {
      case TagFamily.sound:
        _applyTo(sounds, SoundTag.values.asNameMap()[fix.value], fix.action);
      case TagFamily.instrument:
        _applyTo(
          instruments,
          InstrumentTag.values.asNameMap()[fix.value],
          fix.action,
        );
    }
  }

  static void _applyTo<T>(Set<T> tags, T? tag, LabelFixAction action) {
    switch (action) {
      case LabelFixAction.remove:
        if (tag != null) tags.remove(tag);
      case LabelFixAction.set:
        if (tag != null) tags.add(tag);
      case LabelFixAction.clear:
        tags.clear();
      case LabelFixAction.hide:
        break; // Handled library-wide.
    }
  }
}

/// How many songs show one Sound or Instrument tag. [family] tells it apart
/// from a style of the same name (Electronic is also a style group), so
/// search can mark it "Sound" or "Instrument".
class FamilyLabelCount {
  const FamilyLabelCount(this.family, this.label, this.songCount);

  final TagFamily family;

  /// The tag's name: a [SoundTag] or [InstrumentTag] name.
  final String label;
  final int songCount;

  SoundTag? get soundTag =>
      family == TagFamily.sound ? SoundTag.values.asNameMap()[label] : null;

  InstrumentTag? get instrumentTag => family == TagFamily.instrument
      ? InstrumentTag.values.asNameMap()[label]
      : null;

  @override
  bool operator ==(Object other) =>
      other is FamilyLabelCount &&
      other.family == family &&
      other.label == label &&
      other.songCount == songCount;

  @override
  int get hashCode => Object.hash(family, label, songCount);

  @override
  String toString() => 'FamilyLabelCount(${family.name}, $label, $songCount)';
}

/// Every song's Sound and Instrument tags after the rules and fixes.
class FamilyLabels {
  const FamilyLabels({
    this.soundsBySongId = const {},
    this.instrumentsBySongId = const {},
    this.soundCounts = const [],
    this.instrumentCounts = const [],
    this.allSoundCounts = const [],
    this.allInstrumentCounts = const [],
  });

  /// Only songs that show at least one tag of the family.
  final Map<int, Set<SoundTag>> soundsBySongId;
  final Map<int, Set<InstrumentTag>> instrumentsBySongId;

  /// Most songs first, ties in enum order; hidden tags left out.
  final List<FamilyLabelCount> soundCounts;
  final List<FamilyLabelCount> instrumentCounts;

  /// The same with hidden tags (the label picker shows them).
  final List<FamilyLabelCount> allSoundCounts;
  final List<FamilyLabelCount> allInstrumentCounts;
}

/// Song input for [computeFamilyLabels].
typedef SongFamilyScores = ({int songId, SoundInstrumentScores scores});

/// Applies the rules, then [fixes] oldest first (the latest fix wins).
FamilyLabels computeFamilyLabels(
  List<SongFamilyScores> songs,
  List<TagFamilyFix> fixes,
  LabelTuning tuning,
) {
  final fixesBySong = <int, List<TagFamilyFix>>{};
  final hidden = <TagFamily, Set<String>>{};
  for (final fix in fixes) {
    if (fix.action == LabelFixAction.hide) {
      if (fix.value case final value?) (hidden[fix.family] ??= {}).add(value);
    } else if (fix.songId case final songId?) {
      (fixesBySong[songId] ??= []).add(fix);
    }
  }
  final soundsBySongId = <int, Set<SoundTag>>{};
  final instrumentsBySongId = <int, Set<InstrumentTag>>{};
  for (final song in songs) {
    final tags = SongFamilyTags.fromScores(song.scores, tuning);
    for (final fix in fixesBySong[song.songId] ?? const <TagFamilyFix>[]) {
      tags.apply(fix);
    }
    if (tags.sounds.isNotEmpty) soundsBySongId[song.songId] = tags.sounds;
    if (tags.instruments.isNotEmpty) {
      instrumentsBySongId[song.songId] = tags.instruments;
    }
  }
  return FamilyLabels(
    soundsBySongId: soundsBySongId,
    instrumentsBySongId: instrumentsBySongId,
    soundCounts: _familyCounts(
      TagFamily.sound,
      SoundTag.values,
      soundsBySongId.values,
      hidden[TagFamily.sound] ?? const {},
    ),
    instrumentCounts: _familyCounts(
      TagFamily.instrument,
      InstrumentTag.values,
      instrumentsBySongId.values,
      hidden[TagFamily.instrument] ?? const {},
    ),
    allSoundCounts: _familyCounts(
      TagFamily.sound,
      SoundTag.values,
      soundsBySongId.values,
      const {},
    ),
    allInstrumentCounts: _familyCounts(
      TagFamily.instrument,
      InstrumentTag.values,
      instrumentsBySongId.values,
      const {},
    ),
  );
}

List<FamilyLabelCount> _familyCounts<T extends Enum>(
  TagFamily family,
  List<T> order,
  Iterable<Set<T>> tagSets,
  Set<String> hiddenNames,
) {
  final songCounts = <T, int>{};
  for (final tags in tagSets) {
    for (final tag in tags) {
      songCounts[tag] = (songCounts[tag] ?? 0) + 1;
    }
  }
  final shown =
      [
        for (final tag in order)
          if (songCounts[tag] case final count?
              when !hiddenNames.contains(tag.name))
            (tag, count),
      ]..sort((a, b) {
        final byCount = b.$2.compareTo(a.$2);
        return byCount != 0 ? byCount : a.$1.index.compareTo(b.$1.index);
      });
  return [
    for (final (tag, count) in shown) FamilyLabelCount(family, tag.name, count),
  ];
}
