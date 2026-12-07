import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_codec.dart';
import 'package:music_player/data/backup/backup_document.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/smart_rules.dart';

/// Backups made before Party and Acoustic became moods (2026-12-07) still restore, with the same
/// meaning as the database step gives on the phone that made them.
void main() {
  const time = '2026-12-01T00:00:00.000Z';

  BackupDocument read(Map<String, Object?> data) => backupFromJson({
    'format': backupFormatId,
    'version': 1,
    'createdAt': time,
    'songs': [
      {
        'path': '/m/a.mp3',
        'relativePath': 'Music/',
        'fileName': 'a.mp3',
        'title': 'Song A',
        'artist': 'Artist A',
        'album': 'Album A',
        'durationMs': 200000,
      },
    ],
    ...data,
  });

  test('Sound fixes and one-mood fixes become mood fixes', () {
    final document = read({
      'labelFixes': [
        {'song': 0, 'field': 'mood', 'action': 'set', 'value': 'sad', 'createdAt': time},
        {'song': 0, 'field': 'bpm', 'action': 'set', 'value': '120', 'createdAt': time},
      ],
      'tagFamilyFixes': [
        {'song': 0, 'family': 'sound', 'action': 'clear', 'createdAt': time},
        {'song': 0, 'family': 'sound', 'action': 'set', 'value': 'acoustic', 'createdAt': time},
        {'song': 0, 'family': 'sound', 'action': 'set', 'value': 'electronic', 'createdAt': time},
        {'song': 0, 'family': 'instrument', 'action': 'set', 'value': 'piano', 'createdAt': time},
        {'family': 'sound', 'action': 'hide', 'value': 'party', 'createdAt': time},
      ],
    });
    expect(
      [for (final f in document.tagFamilyFixes!) (f.song, f.family, f.action, f.value)],
      [
        (0, TagFamily.mood, LabelFixAction.clear, 'firstFour'),
        (0, TagFamily.mood, LabelFixAction.set, 'sad'),
        (0, TagFamily.mood, LabelFixAction.clear, 'partyAndAcoustic'),
        (0, TagFamily.mood, LabelFixAction.set, 'acoustic'),
        (0, TagFamily.instrument, LabelFixAction.set, 'piano'),
        (null, TagFamily.mood, LabelFixAction.hide, 'party'),
      ],
    );
    expect([for (final f in document.labelFixes!) f.field], [LabelField.bpm]);
  });

  test('Party and Acoustic pins are moods, and Electronic is left out', () {
    final pins = read({
      'pinnedLabels': [
        {'kind': 'sound', 'label': 'electronic'},
        {'kind': 'sound', 'label': 'party'},
        {'kind': 'instrument', 'label': 'piano'},
      ],
    }).pinnedLabels!;
    expect(
      [for (final p in pins) (p.kind, p.label)],
      [(LabelKind.mood, 'party'), (LabelKind.instrument, 'piano')],
    );
  });

  test('a smart playlist with Sound rules keeps its name and meaning', () {
    final playlist = read({
      'smartPlaylists': [
        {
          'name': 'Dance',
          'createdAt': time,
          'updatedAt': time,
          'rules': [
            {
              'field': 'sound',
              'op': 'is',
              'values': ['electronic'],
            },
          ],
        },
      ],
    }).smartPlaylists!.single;
    expect(playlist.name, 'Dance');
    expect(playlist.rules, const [
      SmartRule(field: SmartField.style, op: SmartOp.isAny, values: ['Electronic---']),
    ]);
  });
}
