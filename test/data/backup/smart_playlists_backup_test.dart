import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_codec.dart';
import 'package:music_player/data/backup/backup_document.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/logic/song_sort.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/data/repositories/smart_playlist_repository.dart';
import 'package:music_player/data/repositories/song_facts_repository.dart';

import 'backup_test_kit.dart';

/// Smart playlists in backups: the `smartPlaylists` key, restore (replace all) and its Undo.
void main() {
  const quiet = [
    SmartRule(field: SmartField.vocals, op: SmartOp.isAny, values: ['no']),
    SmartRule(field: SmartField.bpm, op: SmartOp.below, number: 110),
  ];
  const kim = [
    SmartRule(field: SmartField.artist, op: SmartOp.isAny, values: ['Kim']),
  ];

  SmartPlaylistRepository repoOf(BackupPhone phone) => SmartPlaylistRepository(
    phone.db,
    phone.clock.asClock,
    SongFactsRepository(phone.db, const LabelTuning(), const SongTagTuning()),
    const PlayTuning(),
  );

  Future<List<(String, List<SmartRule>)>> smartOf(BackupPhone phone) async => [
    for (final p in await repoOf(phone).all()) (p.name, p.rules),
  ];

  late BackupPhone oldPhone;
  late BackupPhone newPhone;
  setUp(() {
    oldPhone = BackupPhone();
    newPhone = BackupPhone();
  });
  tearDown(() async {
    await oldPhone.close();
    await newPhone.close();
  });

  test('smart playlists go into the backup file and replace the new phone\'s', () async {
    await repoOf(oldPhone).create('Quiet focus', quiet);
    await repoOf(newPhone).create('Old one', kim);

    final document = await oldPhone.service.snapshot();
    final json = backupToJson(document);
    expect(json['smartPlaylists'], [
      {
        'name': 'Quiet focus',
        'createdAt': oldPhone.clock.now.toUtc().toIso8601String(),
        'updatedAt': oldPhone.clock.now.toUtc().toIso8601String(),
        'rules': smartRulesToJson(quiet),
      },
    ]);

    final outcome = await newPhone.service.restore(backupFromJson(json));
    final restored = await smartOf(newPhone);
    expect(restored, hasLength(1));
    expect(restored.single.$1, 'Quiet focus');
    expect(restored.single.$2, quiet);

    await newPhone.service.undo(outcome);
    final undone = await smartOf(newPhone);
    expect(undone.single.$1, 'Old one');
    expect(undone.single.$2, kim);
  });

  test('a Length rule comes back as it was', () async {
    const rules = [
      SmartRule(field: SmartField.length, op: SmartOp.between, number: 180, secondNumber: 300),
      SmartRule(field: SmartField.length, op: SmartOp.longerThan, number: 200),
    ];
    await repoOf(oldPhone).create('Songs, no mixes', rules);
    final json = backupToJson(await oldPhone.service.snapshot());
    await newPhone.service.restore(backupFromJson(json));
    expect((await smartOf(newPhone)).single.$2, rules);
  });

  test('a chord progression rule comes back, also with a name this app does not know', () async {
    const rules = [
      SmartRule(
        field: SmartField.progression,
        op: SmartOp.isAny,
        values: ['axis', 'loop-1-4-6m-5', 'fromANewerApp'],
      ),
    ];
    await repoOf(oldPhone).create('Four chords', rules);
    final json = backupToJson(await oldPhone.service.snapshot());
    await newPhone.service.restore(backupFromJson(json));
    final restored = await smartOf(newPhone);
    expect(restored.single.$1, 'Four chords');
    expect(restored.single.$2, rules);
  });

  group('the sort of a playlist', () {
    const byYear = SongSortChoice(SongSortKey.year, SortDirection.descending);
    const byLength = SongSortChoice(SongSortKey.length, SortDirection.ascending);

    Future<Map<String, Object?>> backupWithSorts() async {
      final playlists = PlaylistRepository(oldPhone.db, oldPhone.clock.asClock);
      await playlists.saveSort(await playlists.create('Evening'), byYear);
      await repoOf(
        oldPhone,
      ).saveSort(await repoOf(oldPhone).create('Quiet focus', quiet), byLength);
      return backupToJson(await oldPhone.service.snapshot());
    }

    Future<(SongSortChoice?, SongSortChoice?)> restoredSorts(Map<String, Object?> json) async {
      await newPhone.service.restore(backupFromJson(json));
      final playlist = (await newPhone.db.playlistQueries.allPlaylists()).single;
      return (playlist.sort, (await repoOf(newPhone).all()).single.sort);
    }

    Map<String, Object?> entryOf(Map<String, Object?> json, String key) =>
        (json[key]! as List).single as Map<String, Object?>;

    test('goes through a backup', () async {
      final json = await backupWithSorts();
      expect(entryOf(json, 'playlists')['sort'], {'by': 'year', 'descending': true});
      expect(await restoredSorts(json), (byYear, byLength));
    });

    test('is none from an older backup, or when this version does not know it', () async {
      final json = await backupWithSorts();
      entryOf(json, 'playlists').remove('sort');
      entryOf(json, 'smartPlaylists')['sort'] = {'by': 'loudness', 'descending': true};
      expect(await restoredSorts(json), (null, null));
    });
  });

  test('a backup without the key leaves smart playlists as they are', () async {
    await repoOf(newPhone).create('Mine', kim);
    final json = backupToJson(BackupDocument(createdAt: DateTime.utc(2026, 12, 6)));
    expect(json.containsKey('smartPlaylists'), isFalse);
    await newPhone.service.restore(backupFromJson(json));
    expect((await smartOf(newPhone)).single.$1, 'Mine');
  });

  test('rules a newer app wrote are dropped; a smart playlist left with none is skipped', () {
    final json = backupToJson(BackupDocument(createdAt: DateTime.utc(2026, 12, 6)))
      ..['smartPlaylists'] = [
        {
          'name': 'Mixed',
          'createdAt': '2026-12-06T08:00:00.000Z',
          'updatedAt': '2026-12-06T08:00:00.000Z',
          'rules': [
            {
              'field': 'artist',
              'op': 'is',
              'values': ['Kim'],
            },
            {'field': 'loudness', 'op': 'below', 'number': -10},
          ],
        },
        {
          'name': 'Only new rules',
          'createdAt': '2026-12-06T08:00:00.000Z',
          'updatedAt': '2026-12-06T08:00:00.000Z',
          'rules': [
            {'field': 'loudness', 'op': 'below', 'number': -10},
          ],
        },
      ];
    final smart = backupFromJson(json).smartPlaylists!;
    expect(smart, hasLength(1));
    expect(smart.single.name, 'Mixed');
    expect(smart.single.rules, kim);
  });
}
