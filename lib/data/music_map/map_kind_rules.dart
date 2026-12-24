import '../config/tuning.dart';
import '../database/enums.dart';
import '../logic/labels.dart';
import '../logic/song_facts.dart';
import 'map_kind.dart';

/// Style groups as `assets/labels/discogs400_styles.json` writes them.
const _stageAndScreen = 'Stage & Screen';
const _classical = 'Classical';
const _rock = 'Rock';
const _electronic = 'Electronic';
const _hipHop = 'Hip Hop';
const _jazz = 'Jazz';
const _blues = 'Blues';
const _folk = 'Folk, World, & Country';
const _jazzAndAcousticGroups = {_jazz, _blues, _folk, 'Brass & Military'};

/// The neighbourhood of one song. The first rule that fits wins, and the last ones fit every song,
/// so each song has one. It looks at the song's own facts only: no other song, and no label hidden
/// in the whole library, can move it.
MapKind mapKindOf(SongFacts song, MusicMapTuning tuning) {
  final style = mapStyleOf(song);
  final group = style?.split(styleGroupSeparator).first;
  final energy = song.energy;
  final isSung = song.hasVocals;
  final hasPiano = song.instruments.contains(InstrumentTag.piano);

  if (group == _stageAndScreen) return MapKind.filmAndGame;
  if (group == _classical) {
    // An orchestra piece often has the tag too. Tags the user has set count as they are.
    final isPianoClear =
        song.fixedFamilies.contains(TagFamily.instrument) ||
        song.pianoScore >= tuning.classicalPianoFromScore;
    return hasPiano && isPianoClear ? MapKind.calmPiano : MapKind.stringsAndOrchestra;
  }

  // Piano covers tagged as Pop, Rock or Electronic.
  final isPianoPiece =
      !isSung &&
      hasPiano &&
      !song.instruments.contains(InstrumentTag.drums) &&
      group != _jazz &&
      group != _blues;
  if (isPianoPiece && energy < tuning.calmPianoBelowEnergy) return MapKind.calmPiano;

  if (group == _rock) {
    final quietBelow = isSung
        ? tuning.quietRockBelowEnergy
        : tuning.quietInstrumentalRockBelowEnergy;
    return energy < quietBelow ? _quiet(isSung: isSung) : MapKind.loudRock;
  }
  if (group == _electronic) {
    if (tuning.ambientStyles.contains(style)) return MapKind.ambientAndDrifting;
    return energy < tuning.quietElectronicBelowEnergy ? _quiet(isSung: isSung) : MapKind.danceBeats;
  }
  if (group == _hipHop) return MapKind.danceBeats;

  final isLoud = song.moods.contains(SongMood.aggressive) && energy > tuning.loudAboveEnergy;
  if (isLoud) return MapKind.loudRock;
  if (group == _folk && isSung && energy < tuning.quietFolkBelowEnergy) return MapKind.softBallads;
  if (_jazzAndAcousticGroups.contains(group)) return MapKind.jazzAndAcoustic;

  // Pop, Funk / Soul, Latin, Reggae, Children's, Non-Music, and songs without a style.
  final isQuiet = energy < tuning.quietBelowEnergy;
  if (isSung) {
    return isQuiet || tuning.balladStyles.contains(style) ? MapKind.softBallads : MapKind.brightPop;
  }
  if (!isQuiet) return MapKind.brightPop;
  return song.moods.contains(SongMood.acoustic)
      ? MapKind.jazzAndAcoustic
      : MapKind.ambientAndDrifting;
}

MapKind _quiet({required bool isSung}) => isSung ? MapKind.softBallads : MapKind.ambientAndDrifting;

/// The one style that places a song: the AI's best guess. After a style fix by the user it is that
/// guess only while the song still has it, else the first of the song's styles by name, because
/// they have no best-first order. Null when it has none.
String? mapStyleOf(SongFacts song) {
  final best = song.aiTopStyle;
  if (!song.fixedFields.contains(LabelField.style) || song.styles.contains(best)) return best;
  return song.styles.isEmpty ? null : song.styles.reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
}
