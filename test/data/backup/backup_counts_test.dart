import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/queries/backup_queries.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/data/repositories/smart_playlist_repository.dart';
import 'package:music_player/data/repositories/song_facts_repository.dart';
import 'package:music_player/platform/models.dart';

import '../test_kit.dart';
import 'backup_test_kit.dart';
import 'chords_backup_test.dart' show chordsRow;

/// "What a backup holds" counts (Settings › Backup).
void main() {
  late BackupPhone phone;
  setUp(() => phone = BackupPhone());
  tearDown(() => phone.close());

  test('smart playlists are counted on their own, next to the user\'s playlists', () async {
    await PlaylistRepository(phone.db, phone.clock.asClock).create('Road trip');
    final smart = SmartPlaylistRepository(
      phone.db,
      phone.clock.asClock,
      SongFactsRepository(phone.db, const LabelTuning(), const SongTagTuning()),
      const PlayTuning(),
    );
    await smart.create('Calm evenings', const [
      SmartRule(field: SmartField.artist, op: SmartOp.isAny, values: ['Mira Vale']),
    ]);
    await smart.create('Fast ones', const [
      SmartRule(field: SmartField.bpm, op: SmartOp.orMore, number: 140),
    ]);

    final counts = await phone.db.backupCounts();

    expect(counts.playlists, 1);
    expect(counts.smartPlaylists, 2);
  });

  test('Chords counts the songs on the phone with chords of either model', () async {
    final ids = await seedSongs(phone.db, [for (var i = 1; i <= 3; i++) scannedSong(i)]);
    for (final (songId, model) in [
      (ids[0], ChordModel.fast),
      (ids[0], ChordModel.detailed),
      (ids[1], ChordModel.detailed),
      (ids[2], ChordModel.fast),
    ]) {
      await phone.db.into(phone.db.songChordResults).insert(chordsRow(songId, model));
    }
    await markMissing(phone.db, [ids[2]]);

    expect((await phone.db.backupCounts()).chordSongs, 2);
  });
}
