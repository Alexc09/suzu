import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/queries/backup_queries.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/data/repositories/smart_playlist_repository.dart';
import 'package:music_player/data/repositories/song_facts_repository.dart';

import 'backup_test_kit.dart';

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
}
