import 'dart:convert';

import '../config/tuning.dart';
import '../database/enums.dart';

/// The six moods (user decision, 2026-12-07). A song can have several. This order is the one
/// every screen lists them in, and ties between the first four go to the earlier one. Names are
/// stored in fixes, pins and smart playlist rules: renaming one needs a migration.
enum SongMood {
  relaxed,
  happy,
  sad,
  aggressive,
  party,
  acoustic;

  /// The strongest of these always shows, however low its score.
  static const List<SongMood> firstFour = [relaxed, happy, sad, aggressive];

  bool get isFirstFour => firstFour.contains(this);
}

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

/// The AI's raw mood and instrument scores of one song. (The Electronic score is measured and
/// stored too, but no tag uses it: Style covers it.)
class MoodInstrumentScores {
  const MoodInstrumentScores({
    this.relaxed,
    this.happy,
    this.sad,
    this.aggressive,
    this.party,
    this.acoustic,
    this.instrumentScoresJson,
  });

  /// No scores at all: no mood and no instrument.
  static const MoodInstrumentScores none = MoodInstrumentScores();

  final double? relaxed;
  final double? happy;
  final double? sad;
  final double? aggressive;

  /// Null when the tags file had none, and then the song is never Party or Acoustic by itself.
  final double? party;
  final double? acoustic;

  /// The 40 Jamendo scores as stored (`{"piano": 0.971, …}`). Kept as text
  /// so decoding happens with the rules, in the background isolate.
  final String? instrumentScoresJson;

  double? scoreOf(SongMood mood) => switch (mood) {
    SongMood.relaxed => relaxed,
    SongMood.happy => happy,
    SongMood.sad => sad,
    SongMood.aggressive => aggressive,
    SongMood.party => party,
    SongMood.acoustic => acoustic,
  };

  /// The instrument scores by Jamendo label; empty when there are none.
  Map<String, double> instrumentScores() =>
      decodeInstrumentScores(instrumentScoresJson);

  /// Whether the AI scored [family] for this song. Without scores the song shows no tag of the
  /// family and Song info offers none to add.
  bool hasScoresOf(TagFamily family) => switch (family) {
    TagFamily.mood => SongMood.values.any((mood) => scoreOf(mood) != null),
    TagFamily.instrument => instrumentScoresJson != null,
  };
}

/// Each instrument tag's score: the highest of its Jamendo labels (every
/// guitar kind counts as Guitar); 0 when the song has none of them.
Map<InstrumentTag, double> instrumentTagScores(
  Map<String, double> instrumentScores,
) {
  final scores = {for (final tag in InstrumentTag.values) tag: 0.0};
  for (final MapEntry(key: label, value: score) in instrumentScores.entries) {
    final tag = instrumentTagByJamendoLabel[label];
    if (tag != null && score > scores[tag]!) scores[tag] = score;
  }
  return scores;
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

/// The strongest of the first four moods; ties go to the earlier one. Null without scores.
SongMood? strongestMood(MoodInstrumentScores scores) {
  SongMood? best;
  for (final mood in SongMood.firstFour) {
    final score = scores.scoreOf(mood);
    if (score != null && (best == null || score > scores.scoreOf(best)!)) best = mood;
  }
  return best;
}

/// The moods the AI gives: every one that scores at least `moodMinScore`, and always the
/// strongest of the first four. A song that is both Sad and Relaxed is only Sad: nearly every sad
/// song also scores as relaxed, so Relaxed would say nothing there (user decision, 2026-12-23).
Set<SongMood> aiMoods(MoodInstrumentScores scores, LabelTuning tuning) {
  final moods = _scoredMoods(scores, tuning);
  return _isSadAndRelaxed(moods) ? (moods..remove(SongMood.relaxed)) : moods;
}

bool _isSadAndRelaxed(Set<SongMood> moods) =>
    moods.contains(SongMood.sad) && moods.contains(SongMood.relaxed);

Set<SongMood> _scoredMoods(MoodInstrumentScores scores, LabelTuning tuning) {
  final strongest = strongestMood(scores);
  return {
    for (final mood in SongMood.values)
      if (mood == strongest ||
          (scores.scoreOf(mood) ?? double.negativeInfinity) >= tuning.moodMinScore)
        mood,
  };
}

/// [moods] as the screens list them (design `inOrder`): the first four, highest score first, then
/// Party, then Acoustic.
List<SongMood> moodsInOrder(Iterable<SongMood> moods, MoodInstrumentScores scores) =>
    moods.toList()..sort((a, b) {
      if (a.isFirstFour && b.isFirstFour) {
        final byScore = (scores.scoreOf(b) ?? 0).compareTo(scores.scoreOf(a) ?? 0);
        if (byScore != 0) return byScore;
      }
      return a.index.compareTo(b.index);
    });

/// The part of the moods a "don't tag" fix clears, stored as the fix's value. Null clears all six,
/// as the "Wrong mood?" sheet does. The parts come from fixes made while Party and Acoustic were
/// "sound" tags: a fix of one kind left the other kind to the AI (`old_sound_tags.dart`). Names
/// are stored: renaming one needs a migration.
enum MoodPart {
  firstFour,
  partyAndAcoustic;

  bool contains(SongMood mood) => mood.isFirstFour == (this == firstFour);
}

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

/// A user fix of a Mood or Instrument tag. [value] is the tag's name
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

/// One song's Mood and Instrument tags while fixes are applied.
class SongFamilyTags {
  SongFamilyTags(this.moods, this.instruments);

  /// The AI's tags for [scores].
  factory SongFamilyTags.fromScores(MoodInstrumentScores scores, LabelTuning tuning) =>
      SongFamilyTags(aiMoods(scores, tuning), aiInstrumentTags(scores.instrumentScores(), tuning))
        .._isRelaxedUnderSad = _isSadAndRelaxed(_scoredMoods(scores, tuning));

  final Set<SongMood> moods;
  final Set<InstrumentTag> instruments;

  /// Relaxed is left out only because the song is Sad ([aiMoods]); "Not Sad" brings it back.
  bool _isRelaxedUnderSad = false;

  /// "Not Party" removes, picking a tag adds, "don't tag" clears the family.
  /// A fix naming an unknown tag changes nothing.
  void apply(TagFamilyFix fix) {
    switch (fix.family) {
      case TagFamily.mood:
        final part = fix.action == LabelFixAction.clear
            ? MoodPart.values.asNameMap()[fix.value]
            : null;
        final mood = SongMood.values.asNameMap()[fix.value];
        part == null ? _applyTo(moods, mood, fix.action) : moods.removeWhere(part.contains);
        _followSad(fix.action, mood, part);
      case TagFamily.instrument:
        _applyTo(
          instruments,
          InstrumentTag.values.asNameMap()[fix.value],
          fix.action,
        );
    }
  }

  void _followSad(LabelFixAction action, SongMood? mood, MoodPart? part) {
    if (!_isRelaxedUnderSad) return;
    final isSadRemoved = action == LabelFixAction.remove && mood == SongMood.sad;
    if (isSadRemoved) moods.add(SongMood.relaxed);
    final isCleared = action == LabelFixAction.clear && part != MoodPart.partyAndAcoustic;
    if (isSadRemoved || isCleared || mood == SongMood.relaxed) _isRelaxedUnderSad = false;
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

/// How many songs show one Mood or Instrument tag. [family] tells it apart
/// from a style of the same name, so search can mark it "Mood" or "Instrument".
class FamilyLabelCount {
  const FamilyLabelCount(this.family, this.label, this.songCount);

  final TagFamily family;

  /// The tag's name: a [SongMood] or [InstrumentTag] name.
  final String label;
  final int songCount;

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

/// Every song's Mood and Instrument tags after the rules and fixes.
class FamilyLabels {
  const FamilyLabels({
    this.moodsBySongId = const {},
    this.instrumentsBySongId = const {},
    this.moodCounts = const [],
    this.instrumentCounts = const [],
    this.allMoodCounts = const [],
    this.allInstrumentCounts = const [],
  });

  /// Only songs that show at least one tag of the family.
  final Map<int, Set<SongMood>> moodsBySongId;
  final Map<int, Set<InstrumentTag>> instrumentsBySongId;

  /// Most songs first, ties in enum order; hidden tags left out.
  final List<FamilyLabelCount> moodCounts;
  final List<FamilyLabelCount> instrumentCounts;

  /// The same with hidden tags (the label picker shows them).
  final List<FamilyLabelCount> allMoodCounts;
  final List<FamilyLabelCount> allInstrumentCounts;
}

/// Song input for [computeFamilyLabels].
typedef SongFamilyScores = ({int songId, MoodInstrumentScores scores});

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
  final moodsBySongId = <int, Set<SongMood>>{};
  final instrumentsBySongId = <int, Set<InstrumentTag>>{};
  for (final song in songs) {
    final tags = SongFamilyTags.fromScores(song.scores, tuning);
    for (final fix in fixesBySong[song.songId] ?? const <TagFamilyFix>[]) {
      tags.apply(fix);
    }
    if (tags.moods.isNotEmpty) moodsBySongId[song.songId] = tags.moods;
    if (tags.instruments.isNotEmpty) {
      instrumentsBySongId[song.songId] = tags.instruments;
    }
  }
  return FamilyLabels(
    moodsBySongId: moodsBySongId,
    instrumentsBySongId: instrumentsBySongId,
    moodCounts: _familyCounts(
      TagFamily.mood,
      SongMood.values,
      moodsBySongId.values,
      hidden[TagFamily.mood] ?? const {},
    ),
    instrumentCounts: _familyCounts(
      TagFamily.instrument,
      InstrumentTag.values,
      instrumentsBySongId.values,
      hidden[TagFamily.instrument] ?? const {},
    ),
    allMoodCounts: _familyCounts(TagFamily.mood, SongMood.values, moodsBySongId.values, const {}),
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

/// One song's Mood or Instrument tags as Song info and the "Wrong
/// mood?" / "Wrong instrument?" sheets show them. Tags are named by their
/// enum name (`party`, `piano`); the UI words them.
class SongFamilyTagView {
  const SongFamilyTagView({
    required this.family,
    required this.hasScores,
    required this.aiTags,
    required this.tags,
    required this.scoreByTag,
    required this.isFixed,
  });

  final TagFamily family;

  /// False when the AI has no scores of this family for the song: it shows no
  /// tags and offers none to add.
  final bool hasScores;

  /// The AI's tags, by the rules alone; instruments highest score first, moods
  /// as [moodsInOrder].
  final List<String> aiTags;

  /// The tags shown after the user's fixes, in the same order.
  final List<String> tags;

  /// The AI's score (0–1) of each tag of the family that has one.
  final Map<String, double> scoreByTag;

  /// "Fixed by you" ([marksAsFixed]).
  final bool isFixed;

  /// Every tag of the family, highest AI score first (ties in enum order).
  List<String> get allTagsByScore => _namesByScore(scoreByTag.keys, scoreByTag);
}

/// [names] highest score first; ties keep [scoreByTag]'s (enum) order.
List<String> _namesByScore(
  Iterable<String> names,
  Map<String, double> scoreByTag,
) {
  final order = scoreByTag.keys.toList();
  return names.toList()..sort((a, b) {
    final byScore = (scoreByTag[b] ?? 0).compareTo(scoreByTag[a] ?? 0);
    return byScore != 0 ? byScore : order.indexOf(a) - order.indexOf(b);
  });
}

/// [family]'s tags of one song with [songFixes] (this song's fixes, oldest
/// first) applied.
SongFamilyTagView songFamilyTagView(
  TagFamily family,
  MoodInstrumentScores scores,
  List<TagFamilyFix> songFixes,
  LabelTuning tuning,
) {
  final ai = SongFamilyTags.fromScores(scores, tuning);
  final shown = SongFamilyTags.fromScores(scores, tuning);
  final familyFixes = [
    for (final fix in songFixes)
      if (fix.family == family) fix,
  ];
  for (final fix in familyFixes) {
    shown.apply(fix);
  }
  final Map<String, double> scoreByTag;
  final List<String> aiTags;
  final List<String> tags;
  switch (family) {
    case TagFamily.mood:
      List<String> ordered(Set<SongMood> moods) => [
        for (final mood in moodsInOrder(moods, scores)) mood.name,
      ];
      scoreByTag = {for (final mood in SongMood.values) mood.name: ?scores.scoreOf(mood)};
      aiTags = ordered(ai.moods);
      tags = ordered(shown.moods);
    case TagFamily.instrument:
      final byTag = instrumentTagScores(scores.instrumentScores());
      scoreByTag = {for (final tag in InstrumentTag.values) tag.name: byTag[tag]!};
      List<String> ordered(Set<InstrumentTag> instruments) =>
          _namesByScore([for (final tag in instruments) tag.name], scoreByTag);
      aiTags = ordered(ai.instruments);
      tags = ordered(shown.instruments);
  }
  return SongFamilyTagView(
    family: family,
    hasScores: scores.hasScoresOf(family),
    aiTags: aiTags,
    tags: tags,
    scoreByTag: scoreByTag,
    isFixed: familyFixes.any(marksAsFixed),
  );
}

/// Whether [fix] of one song shows "Fixed by you" on Song info, and goes away with its Undo: a
/// pick or "don't tag" from the sheet. For moods "Not Party" from a label page counts too
/// (design `moodChanged`); "Not Piano" alone does not.
bool marksAsFixed(TagFamilyFix fix) =>
    fix.action == LabelFixAction.set ||
    fix.action == LabelFixAction.clear ||
    (fix.family == TagFamily.mood && fix.action == LabelFixAction.remove);

/// The fixes that make [songId] show exactly [tagsAfter] of [family]: a
/// "don't tag" that clears the AI's tags, then one pick per tag. The fix
/// stores the full list after the change (design, 2026-12-04), so later
/// rule changes never bring back a tag the user took away.
List<TagFamilyFix> familyFixesFor(
  int songId,
  TagFamily family,
  List<String> tagsAfter,
) => [
  TagFamilyFix(
    songId: songId,
    family: family,
    action: LabelFixAction.clear,
    value: null,
  ),
  for (final tag in tagsAfter)
    TagFamilyFix(
      songId: songId,
      family: family,
      action: LabelFixAction.set,
      value: tag,
    ),
];
