import 'package:music_player/data/chords/chords_repository.dart' show chordModelVersions;
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/platform/models.dart' show ChordModel;

import '../test_kit.dart';
import 'backup_test_kit.dart';

/// The backup of [seedOldBackupLibrary] made when the whole zip was still put together in memory,
/// before notes on songs were in backups.
const String oldBackupPath = 'test/data/backup/files/backup-made-in-memory.zip';

/// The fingerprint of [oldBackupPath] with an empty `notes` list before its `playEvents`: worked out
/// from that file, not with the app's code.
const String oldBackupFingerprint =
    '8e3704bcf818e01479ac3881886bc9f2acd4137beb20cbfa995e8971f8bbcf00';

/// Made-up settings of the phone that made [oldBackupPath].
const Map<String, Object?> oldBackupSettings = {'themeMode': 'dark', 'lyrics.onlineLookup': true};

/// Fills [phone] with the made-up library of [oldBackupPath]: more songs than are read at once,
/// among them a missing one, one whose results are broken and one whose chords are damaged.
Future<void> seedOldBackupLibrary(BackupPhone phone) async {
  final db = phone.db;
  final ids = await seedSongs(db, [
    for (var i = 1; i <= 262; i++)
      scannedSong(i, title: 'Mädé up "$i" 歌 🎵', album: 'Album ${i % 9}'),
  ]);
  await seedPlaylist(db, 'Röad trip', [ids[2], ids[0], ids[2]]);
  await seedPlay(db, ids[4], DateTime.utc(2026, 5, 6, 7));
  for (final (place, id) in ids.indexed) {
    final result = (place.isEven ? fullResult(id) : bareResult(id)).copyWith(
      embedding: madeUpEmbedding(place),
      // Not in local time: the backup must hold the same in every time zone.
      analysedAt: DateTime.utc(2026, 3, 4, 5, 6, 7),
    );
    await db
        .into(db.songAnalysis)
        .insert(place == 7 ? result.copyWith(danceability: double.infinity) : result);
    if (place % 2 == 1) continue;
    for (final model in ChordModel.values) {
      await db
          .into(db.songChordResults)
          .insert(
            SongChordResultsCompanion.insert(
              songId: id,
              model: model,
              modelVersion: chordModelVersions[model]!,
              songDurationMs: 200000,
              chordsJson: place == 8
                  ? '{"key":'
                  : '{"key":${place % 12},"minor":false,"beats":[0,500,1000],'
                        '"chords":[[0,1000,0,"",4],[1000,1500,null,"",null]]}',
              analysedAt: DateTime.utc(2026, 4, 5),
            ),
          );
    }
  }
  await markMissing(db, [ids[10]]);
}
