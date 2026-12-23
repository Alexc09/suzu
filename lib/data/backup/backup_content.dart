import '../settings/effects_store.dart';
import 'backup_analysis.dart';
import 'backup_chords.dart';
import 'backup_document.dart';

/// Whether a backup of [document] (with [analysis] and [chords]) would hold anything of the
/// user's: playlists, favourites, ratings, plays, tag fixes, pinned labels, chord picks, own
/// chord progressions, own sounds, song analysis or saved chords. Settings and sound settings alone don't count: a new
/// app has them too, so a backup of them only would hold nothing the user made.
bool holdsUserData(BackupDocument document, {BackupAnalysis? analysis, BackupChords? chords}) =>
    [
      document.playlists,
      document.smartPlaylists,
      document.favourites,
      document.ratings,
      document.playEvents,
      document.labelFixes,
      document.tagFamilyFixes,
      document.pinnedLabels,
      document.chordPicks,
      document.ownProgressions,
      analysis?.songs,
      chords?.songs,
    ].any((list) => list?.isNotEmpty ?? false) ||
    // Also own sounds this version can't read (made by a newer one): they are the user's too.
    switch (document.settings?[EffectsStore.ownSoundsKey]) {
      List(isNotEmpty: true) => true,
      _ => false,
    };
