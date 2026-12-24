import '../config/tuning.dart';
import '../database/enums.dart';
import 'labels.dart';
import 'long_mix.dart';

export 'mood_instrument_tags.dart' show SongMood;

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
    ((energy - songEnergyLowest) / (songEnergyHighest - songEnergyLowest)).clamp(0.0, 1.0);

/// Every AI tag of one present analysed song that the facts need (no
/// embedding).
class SongTagGuesses {
  const SongTagGuesses({
    required this.labels,
    required this.bpm,
    required this.danceability,
    this.musicalKey,
    this.durationMs = 0,
    this.title = '',
    this.fileName = '',
  });

  final SongLabelGuesses labels;
  final double? bpm;

  /// The file's length and names, for the long-mix rule (`long_mix.dart`).
  final int durationMs;
  final String title;
  final String fileName;

  /// The AI's key, such as `Eb major`; null when there is none.
  final String? musicalKey;
  final double danceability;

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
    required this.moods,
    required this.bpm,
    required this.tempo,
    required this.energy,
    required this.energyWord,
    required this.aiTopStyle,
    required this.aiLanguageCode,
    required this.aiLanguageProbability,
    required this.fixedFields,
    this.instruments = const {},
    this.pianoScore = 0,
    this.fixedFamilies = const {},
    this.musicalKey,
    this.isMix = false,
  });

  final int songId;

  /// A long file of many songs (design §1k): it has no tempo or key of its own, so [bpm],
  /// [tempo] and [musicalKey] are null unless the user set one.
  final bool isMix;

  /// Full style labels ("Pop---K-pop") after the counting rules and fixes.
  final Set<String> styles;
  final bool hasVocals;

  /// Shown language after the rules and fixes; null when none shows.
  final String? languageCode;

  /// Every mood the song shows after the rules and fixes; empty after "don't tag".
  final Set<SongMood> moods;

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

  /// Instrument tags (up to 3 from the AI, more if the user adds them).
  final Set<InstrumentTag> instruments;

  /// How sure the AI is of a piano, 0–1, before fixes: the Piano tag alone also stands on songs
  /// where the piano is one instrument of many.
  final double pianoScore;

  /// Mood / Instrument families with at least one fix for this song.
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
/// tempo and key fixes, oldest first so the latest fix wins. Mood and
/// Instrument tags come with their own [familyFixes].
LibraryFacts computeLibraryFacts(
  List<SongTagGuesses> songs,
  List<UserLabelFix> fixes, {
  required LabelTuning labelTuning,
  required SongTagTuning tagTuning,
  List<TagFamilyFix> familyFixes = const [],
  LongMixTuning longMixTuning = const LongMixTuning(),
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
          longMixTuning,
          fixedFamilies: fixedFamiliesBySong[song.songId] ?? const {},
        ),
    },
  );
}

SongFacts _factsFor(
  SongTagGuesses song,
  LibraryLabels labels,
  List<UserLabelFix> fixes,
  SongTagTuning tuning,
  LongMixTuning longMixTuning, {
  required Set<TagFamily> fixedFamilies,
}) {
  final isMix = LongFileState(
    guess: longFileGuess(
      durationMs: song.durationMs,
      title: song.title,
      fileName: song.fileName,
      tuning: longMixTuning,
    ),
    userSaysMix: userSaysMix(fixes),
  ).isMix;
  var hasVocals = song.labels.hasVocals;
  final bpm = tempoInUse(song.bpm, fixes, isMix: isMix)?.round();
  // A mix has no key of its own either; one the user sets still counts (below).
  var musicalKey = isMix ? null : song.musicalKey;
  for (final fix in fixes) {
    switch (fix.field) {
      case LabelField.vocals:
        hasVocals = vocalsAfterFix(hasVocals, fix);
      case LabelField.key:
        musicalKey = _keyAfterFix(musicalKey, fix);
      case LabelField.style || LabelField.language || LabelField.longFile || LabelField.bpm:
        break; // Styles and languages come from `labels`; the mix answer and the tempo are above.
    }
  }
  final scores = song.labels.scores;
  final energy = songEnergy(
    danceability: song.danceability,
    moodHappy: scores.happy ?? 0,
    moodAggressive: scores.aggressive ?? 0,
    moodRelaxed: scores.relaxed ?? 0,
  );
  final aiStyles = song.labels.styles;
  return SongFacts(
    songId: song.songId,
    styles: labels.stylesBySongId[song.songId] ?? const {},
    hasVocals: hasVocals,
    languageCode: labels.languageBySongId[song.songId],
    moods: labels.families.moodsBySongId[song.songId] ?? const {},
    bpm: bpm,
    tempo: bpm == null ? null : tempoOf(bpm, tuning),
    energy: energy,
    energyWord: energyWordOf(energy, tuning),
    aiTopStyle: aiStyles.isEmpty ? null : aiStyles.first,
    aiLanguageCode: song.labels.languageCode,
    aiLanguageProbability: song.labels.languageProbability,
    fixedFields: {for (final fix in fixes) fix.field},
    instruments: labels.families.instrumentsBySongId[song.songId] ?? const {},
    pianoScore: instrumentTagScores(scores.instrumentScores())[InstrumentTag.piano]!,
    fixedFamilies: fixedFamilies,
    musicalKey: musicalKey,
    isMix: isMix,
  );
}

String? _keyAfterFix(String? key, UserLabelFix fix) => switch (fix.action) {
  LabelFixAction.set => fix.value ?? key,
  LabelFixAction.clear => null,
  LabelFixAction.remove || LabelFixAction.hide => key,
};

SongTempo tempoOf(num bpm, SongTagTuning tuning) => bpm < tuning.tempoMediumFromBpm
    ? SongTempo.slow
    : bpm < tuning.tempoFastFromBpm
    ? SongTempo.medium
    : SongTempo.fast;

/// "Calm" below `energyCalmBelow`, "Energetic" above `energyEnergeticAbove`,
/// "Steady" in between.
SongEnergy energyWordOf(double energy, SongTagTuning tuning) => energy < tuning.energyCalmBelow
    ? SongEnergy.calm
    : energy > tuning.energyEnergeticAbove
    ? SongEnergy.energetic
    : SongEnergy.steady;
