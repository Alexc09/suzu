import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/logic/song_facts.dart';
import 'package:music_player/features/library/song_filter.dart';

/// Filter songs › Sound and Instruments: any pick inside a group, every
/// group across groups, live counts after the user's fixes.
void main() {
  SongFacts facts(
    int songId, {
    Set<SoundTag> sounds = const {},
    Set<InstrumentTag> instruments = const {},
    SongMood mood = SongMood.happy,
  }) => SongFacts(
    songId: songId,
    styles: const {},
    hasVocals: true,
    languageCode: null,
    mood: mood,
    bpm: 100,
    tempo: null,
    energy: 0,
    energyWord: SongEnergy.calm,
    aiTopStyle: null,
    aiLanguageCode: null,
    aiLanguageProbability: null,
    fixedFields: const {},
    sounds: sounds,
    instruments: instruments,
  );

  final library = {
    1: facts(1, sounds: {SoundTag.party}, instruments: {InstrumentTag.synth}),
    2: facts(
      2,
      sounds: {SoundTag.electronic},
      instruments: {InstrumentTag.synth, InstrumentTag.drums},
    ),
    3: facts(
      3,
      sounds: {SoundTag.acoustic},
      instruments: {InstrumentTag.piano},
    ),
    4: facts(4, mood: SongMood.sad), // No Sound or Instrument tag.
  };

  test('any sound inside the group, and every group across groups', () {
    final partyOrElectronic = FilterSelection.none
        .toggleSound(SoundTag.party)
        .toggleSound(SoundTag.electronic);
    expect(filterSongIds([1, 2, 3, 4], library, partyOrElectronic), [1, 2]);

    final withDrums = partyOrElectronic.toggleInstrument(InstrumentTag.drums);
    expect(filterSongIds([1, 2, 3, 4], library, withDrums), [2]);
    expect(withDrums.pickCount, 3);

    final withMood = FilterSelection.none
        .toggleInstrument(InstrumentTag.synth)
        .toggleMood(SongMood.sad);
    expect(filterSongIds([1, 2, 3, 4], library, withMood), isEmpty);
  });

  test('each chip counts the songs it would add, against the other groups', () {
    final selection = FilterSelection.none.toggleSound(SoundTag.party);
    final counts = countFilterChips(library, selection);
    expect(counts.matchCount, 1);
    // Sound counts leave the Sound picks out.
    expect(counts.soundCounts, {
      SoundTag.party: 1,
      SoundTag.acoustic: 1,
      SoundTag.electronic: 1,
    });
    // Instrument counts keep the Sound pick: only song 1 is Party.
    expect(counts.instrumentCounts[InstrumentTag.synth], 1);
    expect(counts.instrumentCounts[InstrumentTag.drums], 0);
    expect(counts.instrumentCounts[InstrumentTag.piano], 0);
  });

  test('picks are values: toggling twice gives the empty filter back', () {
    final once = FilterSelection.none.toggleInstrument(InstrumentTag.violin);
    expect(once, isNot(FilterSelection.none));
    expect(once.toggleInstrument(InstrumentTag.violin), FilterSelection.none);
  });
}
