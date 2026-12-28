import 'package:collection/collection.dart';
import 'package:drift/drift.dart';

import '../logic/song_sort.dart';
import '../backup/backup_document.dart';
import '../backup/backup_restore_plan.dart';
import '../backup/backup_song_matcher.dart';
import '../database/app_database.dart';
import '../logic/smart_rules.dart';
import 'backup_chords_queries.dart';
import 'lyric_shift_queries.dart';
import 'own_progression_queries.dart';

/// How much of each kind the app holds now ("What a backup holds").
typedef BackupCounts = ({
  int playlists,
  int smartPlaylists,
  int favourites,
  int ratings,
  int notes,
  int tagFixes,
  int analysedSongs,
  int chordSongs,
  int ownProgressions,
});

/// A song file for a backup with the songs in it.
typedef SongFileForBackup = ({
  int mediaStoreId,
  String path,
  String title,
  int sizeBytes,
  bool isMissing,
});

/// Android's oldest SQLite takes 999 values in one query.
const int _mostPathsAtOnce = 900;

/// Reads and writes for Settings › Backup and Restore from backup.
extension BackupQueries on AppDatabase {
  Future<BackupCounts> backupCounts() async {
    Future<int> count(TableInfo<Table, Object?> table) async {
      final rows = selectOnly(table)..addColumns([countAll()]);
      return (await rows.getSingle()).read(countAll())!;
    }

    return (
      playlists: await count(playlists),
      smartPlaylists: await count(smartPlaylists),
      favourites: await count(favourites),
      ratings: await count(ratings),
      notes: await count(songNotes),
      tagFixes: await count(labelFixes) + await count(tagFamilyFixes),
      analysedSongs: await analysisQueries.presentAnalysedSongCount(),
      chordSongs: await presentSongsWithChordsCount(),
      ownProgressions: await count(ownProgressions),
    );
  }

  /// The files of all songs the library knows, in the order of their paths. Also the missing ones:
  /// their card may be out, or back since the last scan.
  Future<List<SongFileForBackup>> songFilesForBackup() async {
    final rows = selectOnly(songs)
      ..addColumns([songs.mediaStoreId, songs.path, songs.title, songs.sizeBytes, songs.isMissing])
      ..orderBy([OrderingTerm(expression: songs.path), OrderingTerm(expression: songs.id)]);
    return [
      for (final row in await rows.get())
        (
          mediaStoreId: row.read(songs.mediaStoreId)!,
          path: row.read(songs.path)!,
          title: row.read(songs.title)!,
          sizeBytes: row.read(songs.sizeBytes)!,
          isMissing: row.read(songs.isMissing)!,
        ),
    ];
  }

  /// The artists of the songs at [paths], by path; songs without one are left out.
  Future<Map<String, String>> artistsOfFiles(List<String> paths) async {
    final artists = <String, String>{};
    for (final some in paths.slices(_mostPathsAtOnce)) {
      final rows = selectOnly(songs)
        ..addColumns([songs.path, songs.artist])
        ..where(songs.path.isIn(some));
      for (final row in await rows.get()) {
        if (row.read(songs.artist) case final artist?) artists[row.read(songs.path)!] = artist;
      }
    }
    return artists;
  }

  /// The songs that were there at the last scan, and their size together. When every song is missing
  /// (all on a card that is out), all of them: the library is not empty.
  Future<({int count, int bytes})> songFilesSize() async {
    final count = countAll();
    final bytes = songs.sizeBytes.sum();
    final rows =
        await (selectOnly(songs)
              ..addColumns([count, bytes])
              ..groupBy([songs.isMissing])
              // False comes first.
              ..orderBy([OrderingTerm(expression: songs.isMissing)]))
            .get();
    if (rows.isEmpty) return (count: 0, bytes: 0);
    final row = rows.first;
    return (count: row.read(count)!, bytes: row.read(bytes) ?? 0);
  }

  /// Everything a backup holds from the database, with each referred-to song listed once.
  /// [settings] are already filtered (no per-phone keys).
  Future<BackupDocument> readBackupSnapshot({
    required DateTime createdAt,
    required String? appVersion,
    required Map<String, Object?> settings,
    Map<String, Object?>? soundSettings,
  }) => transaction(() async {
    final playlistRows = await (select(
      playlists,
    )..orderBy([(p) => OrderingTerm(expression: p.id)])).get();
    final entryRows =
        await (select(playlistSongs)..orderBy([
              (e) => OrderingTerm(expression: e.playlistId),
              (e) => OrderingTerm(expression: e.position),
              (e) => OrderingTerm(expression: e.id),
            ]))
            .get();
    final favouriteRows = await (select(
      favourites,
    )..orderBy([(f) => OrderingTerm(expression: f.addedAt)])).get();
    final ratingRows = await select(ratings).get();
    final noteRows = await select(songNotes).get();
    final playRows =
        await (select(playEvents)..orderBy([
              (e) => OrderingTerm(expression: e.startedAt),
              (e) => OrderingTerm(expression: e.id),
            ]))
            .get();
    final labelFixRows = await (select(
      labelFixes,
    )..orderBy([(f) => OrderingTerm(expression: f.id)])).get();
    final familyFixRows = await (select(
      tagFamilyFixes,
    )..orderBy([(f) => OrderingTerm(expression: f.id)])).get();
    final pinRows = await (select(
      pinnedLabels,
    )..orderBy([(p) => OrderingTerm(expression: p.position)])).get();
    final smartRows = await smartPlaylistQueries.all();
    final chordPickRows = await select(songChordPicks).get();
    final lyricShiftRows = await select(songLyricShifts).get();

    final songKeys = <BackupSongKey>[];
    final placeBySongId = <int, int>{};
    final wantedIds = {
      for (final e in entryRows) e.songId,
      for (final f in favouriteRows) f.songId,
      for (final r in ratingRows) r.songId,
      for (final n in noteRows) n.songId,
      for (final p in playRows) p.songId,
      for (final f in labelFixRows) ?f.songId,
      for (final f in familyFixRows) ?f.songId,
      for (final p in chordPickRows) p.songId,
      for (final s in lyricShiftRows) s.songId,
    };
    final songQuery = selectOnly(songs)
      ..addColumns([
        songs.id,
        songs.path,
        songs.relativePath,
        songs.fileName,
        songs.title,
        songs.artist,
        songs.album,
        songs.durationMs,
      ])
      ..orderBy([OrderingTerm(expression: songs.id)]);
    for (final row in await songQuery.get()) {
      final id = row.read(songs.id)!;
      if (!wantedIds.contains(id)) continue;
      placeBySongId[id] = songKeys.length;
      songKeys.add(
        BackupSongKey(
          path: row.read(songs.path)!,
          relativePath: row.read(songs.relativePath)!,
          fileName: row.read(songs.fileName)!,
          title: row.read(songs.title)!,
          artist: row.read(songs.artist)!,
          album: row.read(songs.album)!,
          durationMs: row.read(songs.durationMs)!,
        ),
      );
    }
    int place(int songId) => placeBySongId[songId]!;
    final songsByPlaylist = <int, List<int>>{};
    for (final entry in entryRows) {
      songsByPlaylist.putIfAbsent(entry.playlistId, () => []).add(place(entry.songId));
    }
    return BackupDocument(
      createdAt: createdAt,
      appVersion: appVersion,
      songs: songKeys,
      playlists: [
        for (final p in playlistRows)
          BackupPlaylist(
            name: p.name,
            createdAt: p.createdAt,
            updatedAt: p.updatedAt,
            songs: songsByPlaylist[p.id] ?? const [],
            sort: SongSortChoice.fromSaved(p.sortKey, isDescending: p.isSortDescending),
          ),
      ],
      favourites: [
        for (final f in favouriteRows) BackupFavourite(song: place(f.songId), addedAt: f.addedAt),
      ],
      ratings: [
        for (final r in ratingRows)
          BackupRating(song: place(r.songId), stars: r.stars, ratedAt: r.ratedAt),
      ],
      notes: [
        for (final n in noteRows)
          BackupSongNote(song: place(n.songId), words: n.words, writtenAt: n.writtenAt),
      ],
      playEvents: [
        for (final p in playRows)
          BackupPlayEvent(
            song: place(p.songId),
            startedAt: p.startedAt,
            playedMs: p.playedMs,
            outcome: p.outcome,
            playKey: p.playKey,
          ),
      ],
      labelFixes: [
        for (final f in labelFixRows)
          BackupLabelFix(
            song: f.songId == null ? null : place(f.songId!),
            field: f.field,
            action: f.action,
            value: f.value,
            createdAt: f.createdAt,
          ),
      ],
      tagFamilyFixes: [
        for (final f in familyFixRows)
          BackupTagFamilyFix(
            song: f.songId == null ? null : place(f.songId!),
            family: f.family,
            action: f.action,
            value: f.value,
            createdAt: f.createdAt,
          ),
      ],
      pinnedLabels: [for (final p in pinRows) BackupPinnedLabel(kind: p.kind, label: p.label)],
      chordPicks: [
        for (final p in chordPickRows) BackupChordPick(song: place(p.songId), model: p.model),
      ],
      lyricShifts: lyricShiftRows.isEmpty
          ? null
          : [
              for (final s in lyricShiftRows)
                BackupLyricShift(song: place(s.songId), timesKey: s.timesKey, shiftMs: s.shiftMs),
            ],
      settings: settings,
      soundSettings: soundSettings,
      ownProgressions: await readOwnProgressions(),
      smartPlaylists: [
        for (final p in smartRows)
          BackupSmartPlaylist(
            name: p.name,
            createdAt: p.createdAt,
            updatedAt: p.updatedAt,
            rules: smartRulesFromJsonText(p.rulesJson),
            sort: SongSortChoice.fromSaved(p.sortKey, isDescending: p.isSortDescending),
          ),
      ],
    );
  });

  /// Every song row (present or missing), with the columns matching needs.
  Future<List<MatchableSong>> matchableSongs() async {
    final query = selectOnly(songs)
      ..addColumns([
        songs.id,
        songs.path,
        songs.relativePath,
        songs.fileName,
        songs.title,
        songs.artist,
        songs.durationMs,
        songs.isMissing,
      ]);
    return [
      for (final row in await query.get())
        MatchableSong(
          id: row.read(songs.id)!,
          path: row.read(songs.path)!,
          relativePath: row.read(songs.relativePath)!,
          fileName: row.read(songs.fileName)!,
          title: row.read(songs.title)!,
          artist: row.read(songs.artist)!,
          durationMs: row.read(songs.durationMs)!,
          isMissing: row.read(songs.isMissing)!,
        ),
    ];
  }

  /// Writes [plan] in one transaction: each present kind replaces its table; plays are added to
  /// the history (a play whose key, or for keyless plays whose song and start, is already saved
  /// is skipped). Returns the ids of the plays it added, so an undo can take them out again.
  Future<List<int>> applyRestorePlan(RestorePlan plan) => transaction(() async {
    if (plan.playlists case final planned?) {
      await delete(playlistSongs).go();
      await delete(playlists).go();
      for (final playlist in planned) {
        final id = await into(playlists).insert(
          PlaylistsCompanion.insert(
            name: playlist.name,
            createdAt: playlist.createdAt,
            updatedAt: playlist.updatedAt,
            sortKey: Value(playlist.sort?.key.name),
            isSortDescending: Value(playlist.sort?.isDescending),
          ),
        );
        await batch(
          (batch) => batch.insertAll(playlistSongs, [
            for (final (position, songId) in playlist.songIds.indexed)
              PlaylistSongsCompanion.insert(playlistId: id, songId: songId, position: position),
          ]),
        );
      }
    }
    if (plan.favourites case final planned?) {
      await delete(favourites).go();
      await batch(
        (batch) => batch.insertAll(favourites, [
          for (final f in planned)
            FavouritesCompanion.insert(songId: Value(f.songId), addedAt: f.addedAt),
        ]),
      );
    }
    if (plan.ratings case final planned?) {
      await delete(ratings).go();
      await batch(
        (batch) => batch.insertAll(ratings, [
          for (final r in planned)
            RatingsCompanion.insert(songId: Value(r.songId), stars: r.stars, ratedAt: r.ratedAt),
        ]),
      );
    }
    if (plan.notes case final planned?) {
      await delete(songNotes).go();
      await batch(
        (batch) => batch.insertAll(songNotes, [
          for (final n in planned)
            SongNotesCompanion.insert(
              songId: Value(n.songId),
              words: n.words,
              writtenAt: n.writtenAt,
            ),
        ]),
      );
    }
    if (plan.labelFixes case final planned?) {
      await delete(labelFixes).go();
      await batch(
        (batch) => batch.insertAll(labelFixes, [
          for (final f in planned)
            LabelFixesCompanion.insert(
              songId: Value(f.songId),
              field: f.field,
              action: f.action,
              value: Value(f.value),
              createdAt: f.createdAt,
            ),
        ]),
      );
    }
    if (plan.tagFamilyFixes case final planned?) {
      await delete(tagFamilyFixes).go();
      await batch(
        (batch) => batch.insertAll(tagFamilyFixes, [
          for (final f in planned)
            TagFamilyFixesCompanion.insert(
              songId: Value(f.songId),
              family: f.family,
              action: f.action,
              value: Value(f.value),
              createdAt: f.createdAt,
            ),
        ]),
      );
    }
    if (plan.pinnedLabels case final planned?) {
      await delete(pinnedLabels).go();
      final seen = <(LabelKind, String)>{};
      await batch(
        (batch) => batch.insertAll(pinnedLabels, [
          for (final (position, pin) in planned.where((p) => seen.add((p.kind, p.label))).indexed)
            PinnedLabelsCompanion.insert(kind: pin.kind, label: pin.label, position: position),
        ]),
      );
    }
    if (plan.smartPlaylists case final planned?) {
      await delete(smartPlaylists).go();
      await batch(
        (batch) => batch.insertAll(smartPlaylists, [
          for (final p in planned)
            SmartPlaylistsCompanion.insert(
              name: p.name,
              rulesJson: smartRulesToJsonText(p.rules),
              createdAt: p.createdAt,
              updatedAt: p.updatedAt,
              sortKey: Value(p.sort?.key.name),
              isSortDescending: Value(p.sort?.isDescending),
            ),
        ]),
      );
    }
    if (plan.ownProgressions case final planned?) await replaceOwnProgressions(planned);
    if (plan.chordPicks case final planned?) {
      await delete(songChordPicks).go();
      await batch(
        (batch) => batch.insertAll(songChordPicks, [
          for (final MapEntry(key: songId, value: model) in planned.entries)
            SongChordPicksCompanion.insert(songId: Value(songId), model: model),
        ]),
      );
    }
    await fillInLyricShifts(plan.lyricShifts, toleranceMs: _sameFileToleranceMs);
    return _mergePlays(plan.plays ?? const []);
  });

  Future<List<int>> _mergePlays(
    List<({int songId, DateTime startedAt, int playedMs, PlayOutcome outcome, String? playKey})>
    plays,
  ) async {
    if (plays.isEmpty) return const [];
    // Plays from before the playback service gave keys: matched by song and start instead. In
    // milliseconds: the database gives local times and a backup file UTC, which are never equal.
    final keylessQuery = selectOnly(playEvents)
      ..addColumns([playEvents.songId, playEvents.startedAt])
      ..where(playEvents.playKey.isNull());
    final keyless = {
      for (final row in await keylessQuery.get())
        (row.read(playEvents.songId)!, row.read(playEvents.startedAt)!.millisecondsSinceEpoch),
    };
    final added = <int>[];
    for (final play in plays) {
      if (play.playKey == null &&
          !keyless.add((play.songId, play.startedAt.millisecondsSinceEpoch))) {
        continue;
      }
      final row = await into(playEvents).insertReturningOrNull(
        PlayEventsCompanion.insert(
          songId: play.songId,
          startedAt: play.startedAt,
          playedMs: play.playedMs,
          outcome: play.outcome,
          playKey: Value(play.playKey),
        ),
        mode: InsertMode.insertOrIgnore,
      );
      if (row != null) added.add(row.id);
    }
    return added;
  }

  /// Takes out plays a restore added (Undo restore).
  Future<void> deletePlayEvents(List<int> ids) async {
    for (var start = 0; start < ids.length; start += _deleteChunk) {
      final chunk = ids.sublist(start, (start + _deleteChunk).clamp(0, ids.length));
      await (delete(playEvents)..where((e) => e.id.isIn(chunk))).go();
    }
  }
}

/// A file whose length is this near to the backup's is the same one, as in `library.sameSongToleranceSeconds`.
const int _sameFileToleranceMs = 2000;

/// SQLite allows a limited number of values in one statement.
const int _deleteChunk = 500;
