import '../settings/effects_store.dart';
import 'backup_document.dart';

/// Whether a backup of [document] (with AI results or saved chords next to it) would hold anything
/// of the user's: playlists, favourites, ratings, notes, plays, tag fixes, pinned labels, chord picks,
/// lyric shifts, own chord progressions, own sounds, song analysis or saved chords. Settings and sound settings alone
/// don't count: a new app has them too, so a backup of them only would hold nothing the user made.
bool holdsUserData(BackupDocument document, {bool hasAnalysis = false, bool hasChords = false}) =>
    hasAnalysis ||
    hasChords ||
    [
      document.playlists,
      document.smartPlaylists,
      document.favourites,
      document.ratings,
      document.notes,
      document.playEvents,
      document.labelFixes,
      document.tagFamilyFixes,
      document.pinnedLabels,
      document.chordPicks,
      document.lyricShifts,
      document.ownProgressions,
    ].any((list) => list?.isNotEmpty ?? false) ||
    // Also own sounds this version can't read (made by a newer one): they are the user's too.
    switch (document.settings?[EffectsStore.ownSoundsKey]) {
      List(isNotEmpty: true) => true,
      _ => false,
    };
