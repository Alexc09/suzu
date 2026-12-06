import '../config/tuning.dart';
import '../database/enums.dart';
import 'labels.dart';

/// The four moods the AI rates. Ties for the strongest mood go to the
/// earlier one in this order (the Filter sheet's order, spec §4.28).
enum SongMood { relaxed, happy, sad, aggressive }

/// Tempo word for a BPM (spec §6.2): cut-offs in `songTags` of tuning.json.
enum SongTempo { slow, medium, fast }

/// Energy word (spec §0 "Energy"): cut-offs in `songTags` of tuning.json.
enum SongEnergy { calm, steady, energetic }

/// Energy = (danceability + happy + aggressive)/3 − relaxed/3
/// (docs/architecture.md › Data). BPM is left out on purpose: most fast
/// songs in the test library are also relaxed.
double songEnergy({
  required double danceability,
  required double moodHappy,
  required double moodAggressive,
  required double moodRelaxed,
}) => (danceability + moodHappy + moodAggressive) / 3 - moodRelaxed / 3;

/// The lowest and highest energy the formula can give (every score is 0–1):
/// all relaxed → −1/3; danceable, happy and aggressive, not relaxed → 1.
const double songEnergyLowest = -1 / 3;
const double songEnergyHighest = 1;

/// Where a song sits on the Calm–Energetic scale, 0–1. Spreads the formula's
/// whole range over the scale, so calm songs (energy below 0) do not all sit
/// at the left end (design change 24, 2026-12-05).
double songEnergyScalePosition(double energy) =>
    ((energy - songEnergyLowest) / (songEnergyHighest - songEnergyLowest))
        .clamp(0.0, 1.0);

/// Every AI tag of one present analysed song that the facts need (no
/// embedding).
class SongTagGuesses {
  const SongTagGuesses({
    required this.labels,
    required this.bpm,
    required this.danceability,
    required this.moodHappy,
    required this.moodSad,
    required this.moodRelaxed,
    required this.moodAggressive,
    this.musicalKey,
  });

  final SongLabelGuesses labels;
  final double? bpm;

  /// The AI's key, such as `Eb major`; null when there is none.
  final String? musicalKey;
  final double danceability;
  final double moodHappy;
  final double moodSad;
  final double moodRelaxed;
  final double moodAggressive;

  int get songId => labels.songId;
}

/// One song's tags after the user's fixes, for Filter, Search chips and
/// "Fix similar songs too?".
class SongFacts {
  const SongFacts({
    required this.songId,
    required this.styles,
    required this.hasVocals,
    required this.languageCode,
    required this.mood,
    required this.bpm,
    required this.tempo,
    required this.energy,
    required this.energyWord,
    required this.aiTopStyle,
    required this.aiLanguageCode,
    required this.aiLanguageProbability,
    required this.fixedFields,
    this.sounds = const {},
    this.instruments = const {},
    this.fixedFamilies = const {},
    this.musicalKey,
  });

  final int songId;

  /// Full style labels ("Pop---K-pop") after the counting rules and fixes.
  final Set<String> styles;
  final bool hasVocals;

  /// Shown language after the rules and fixes; null when none shows.
  final String? languageCode;

  /// Strongest mood, or the user's pick; null after "don't tag".
  final SongMood? mood;

  /// Rounded BPM, or the user's pick; null when there is none.
  final int? bpm;
  final SongTempo? tempo;

  /// From the AI's scores (mood fixes do not change it).
  final double energy;
  final SongEnergy energyWord;

  /// The AI's own first style guess and raw language guess, before fixes.
  final String? aiTopStyle;
  final String? aiLanguageCode;
  final double? aiLanguageProbability;

  /// Fields with at least one fix for this song ("Hide this label" is
  /// library-wide and not counted).
  final Set<LabelField> fixedFields;

  /// Sound tags (Party, Acoustic, Electronic) after the rules and fixes;
  /// empty shows nothing (not "unknown").
  final Set<SoundTag> sounds;

  /// Instrument tags (up to 3 from the AI, more if the user adds them).
  final Set<InstrumentTag> instruments;

  /// Sound / Instrument families with at least one fix for this song.
  final Set<TagFamily> fixedFamilies;

  /// Key such as `C major`, or the user's pick; null when there is none or after "don't tag".
  final String? musicalKey;
}

/// The library's labels and every song's facts, from one load.
class LibraryFacts {
  const LibraryFacts({required this.labels, required this.factsBySongId});
  final LibraryLabels labels;
  final Map<int, SongFacts> factsBySongId;
}

/// Applies the label rules (`computeLibraryLabels`) and the user's vocals,
/// mood and tempo fixes, oldest first so the latest fix wins. Sound and
/// Instrument tags come with their own [familyFixes].
LibraryFacts computeLibraryFacts(
  List<SongTagGuesses> songs,
  List<UserLabelFix> fixes, {
  required LabelTuning labelTuning,
  required SongTagTuning tagTuning,
  List<TagFamilyFix> familyFixes = const [],
}) {
  final labels = computeLibraryLabels(
    [for (final song in songs) song.labels],
    fixes,
    labelTuning,
    familyFixes: familyFixes,
  );
  final fixesBySong = <int, List<UserLabelFix>>{};
  for (final fix in fixes) {
    final songId = fix.songId;
    if (songId != null) (fixesBySong[songId] ??= []).add(fix);
  }
  final fixedFamiliesBySong = <int, Set<TagFamily>>{};
  for (final fix in familyFixes) {
    final songId = fix.songId;
    if (songId != null) (fixedFamiliesBySong[songId] ??= {}).add(fix.family);
  }
  return LibraryFacts(
    labels: labels,
    factsBySongId: {
      for (final song in songs)
        song.songId: _factsFor(
          song,
          labels,
          fixesBySong[song.songId] ?? const [],
          tagTuning,
          fixedFamilies: fixedFamiliesBySong[song.songId] ?? const {},
        ),
    },
  );
}

SongFacts _factsFor(
  SongTagGuesses song,
  LibraryLabels labels,
  List<UserLabelFix> fixes,
  SongTagTuning tuning, {
  required Set<TagFamily> fixedFamilies,
}) {
  var hasVocals = song.labels.hasVocals;
  SongMood? mood = strongestMood(song);
  var bpm = song.bpm?.round();
  var musicalKey = song.musicalKey;
  for (final fix in fixes) {
    switch (fix.field) {
      case LabelField.vocals:
        hasVocals = vocalsAfterFix(hasVocals, fix);
      case LabelField.mood:
        mood = _moodAfterFix(mood, fix);
      case LabelField.bpm:
        bpm = _bpmAfterFix(bpm, fix);
      case LabelField.key:
        musicalKey = _keyAfterFix(musicalKey, fix);
      case LabelField.style || LabelField.language:
        break; // Styles and languages come from `labels`.
    }
  }
  final energy = songEnergy(
    danceability: song.danceability,
    moodHappy: song.moodHappy,
    moodAggressive: song.moodAggressive,
    moodRelaxed: song.moodRelaxed,
  );
  final aiStyles = song.labels.styles;
  return SongFacts(
    songId: song.songId,
    styles: labels.stylesBySongId[song.songId] ?? const {},
    hasVocals: hasVocals,
    languageCode: labels.languageBySongId[song.songId],
    mood: mood,
    bpm: bpm,
    tempo: bpm == null ? null : tempoOf(bpm, tuning),
    energy: energy,
    energyWord: energyWordOf(energy, tuning),
    aiTopStyle: aiStyles.isEmpty ? null : aiStyles.first,
    aiLanguageCode: song.labels.languageCode,
    aiLanguageProbability: song.labels.languageProbability,
    fixedFields: {for (final fix in fixes) fix.field},
    sounds: labels.families.soundsBySongId[song.songId] ?? const {},
    instruments: labels.families.instrumentsBySongId[song.songId] ?? const {},
    fixedFamilies: fixedFamilies,
    musicalKey: musicalKey,
  );
}

SongMood? _moodAfterFix(SongMood? mood, UserLabelFix fix) =>
    switch (fix.action) {
      LabelFixAction.set => SongMood.values.asNameMap()[fix.value] ?? mood,
      LabelFixAction.clear => null,
      LabelFixAction.remove => fix.value == mood?.name ? null : mood,
      LabelFixAction.hide => mood,
    };

int? _bpmAfterFix(int? bpm, UserLabelFix fix) => switch (fix.action) {
  LabelFixAction.set => int.tryParse(fix.value ?? '') ?? bpm,
  LabelFixAction.clear => null,
  LabelFixAction.remove || LabelFixAction.hide => bpm,
};

String? _keyAfterFix(String? key, UserLabelFix fix) => switch (fix.action) {
  LabelFixAction.set => fix.value ?? key,
  LabelFixAction.clear => null,
  LabelFixAction.remove || LabelFixAction.hide => key,
};

/// The mood with the highest score; ties go to the earlier [SongMood].
SongMood strongestMood(SongTagGuesses song) {
  final scores = {
    SongMood.relaxed: song.moodRelaxed,
    SongMood.happy: song.moodHappy,
    SongMood.sad: song.moodSad,
    SongMood.aggressive: song.moodAggressive,
  };
  var best = SongMood.relaxed;
  for (final mood in SongMood.values) {
    if (scores[mood]! > scores[best]!) best = mood;
  }
  return best;
}

SongTempo tempoOf(num bpm, SongTagTuning tuning) =>
    bpm < tuning.tempoMediumFromBpm
    ? SongTempo.slow
    : bpm < tuning.tempoFastFromBpm
    ? SongTempo.medium
    : SongTempo.fast;

/// "Calm" below `energyCalmBelow`, "Energetic" above `energyEnergeticAbove`,
/// "Steady" in between.
SongEnergy energyWordOf(double energy, SongTagTuning tuning) =>
    energy < tuning.energyCalmBelow
    ? SongEnergy.calm
    : energy > tuning.energyEnergeticAbove
    ? SongEnergy.energetic
    : SongEnergy.steady;
