import 'package:drift/drift.dart';

import '../../platform/models.dart' show ChordModel;
import '../migrations/migrations.dart';
import '../queries/analysis_queries.dart';
import '../queries/chord_queries.dart';
import '../queries/favourite_queries.dart';
import '../queries/label_queries.dart';
import '../queries/play_event_queries.dart';
import '../queries/playlist_queries.dart';
import '../queries/smart_playlist_queries.dart';
import '../queries/song_queries.dart';
import '../queries/tag_family_fix_queries.dart';
import 'enums.dart';
import 'tables.dart';

export 'enums.dart';

part 'app_database.g.dart';

/// The app's SQLite database. Open it with `openAppDatabase()` on the phone
/// or pass an in-memory executor in tests.
@DriftDatabase(
  tables: [
    Songs,
    MusicFolders,
    SongAnalysis,
    LabelFixes,
    TagFamilyFixes,
    Playlists,
    PlaylistSongs,
    PlayEvents,
    Favourites,
    Ratings,
    PinnedLabels,
    SmartPlaylists,
    SongChordResults,
    SongChordPicks,
    SongProgressionResults,
    OwnProgressions,
    SongLyricShifts,
    SongNotes,
  ],
  daos: [
    SongQueries,
    AnalysisQueries,
    PlaylistQueries,
    PlayEventQueries,
    FavouriteQueries,
    LabelQueries,
    TagFamilyFixQueries,
    SmartPlaylistQueries,
    ChordQueries,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration => buildMigrationStrategy(this);
}
