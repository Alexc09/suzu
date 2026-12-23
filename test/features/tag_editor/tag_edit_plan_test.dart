import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/tag_editor/edited_song.dart';
import 'package:music_player/features/tag_editor/tag_draft.dart';
import 'package:music_player/features/tag_editor/tag_edit_plan.dart';
import 'package:music_player/features/tag_editor/tag_field.dart';

import 'tag_editor_test_kit.dart';

final _now = DateTime(2026, 12, 6);

TagEditLogic _logic(List<EditedSong> songs, [TagDraft draft = const TagDraft()]) =>
    TagEditLogic(songs, draft, now: _now);

void main() {
  test('fields show the file values; the year is the first 4 digits of DATE', () {
    final logic = _logic([
      editedSong(
        1,
        tags: {
          'TITLE': ['One'],
          'ARTIST': ['Alpha', 'Beta'],
          'DATE': ['2016-05-01'],
          'TRACKNUMBER': ['3/12'],
        },
      ),
    ]);
    expect(logic.textOf(TagField.title), 'One');
    expect(logic.textOf(TagField.artist), 'Alpha, Beta');
    expect(logic.shownNames(TagField.artist), ['Alpha', 'Beta']);
    expect(logic.textOf(TagField.year), '2016');
    expect(logic.textOf(TagField.trackNumber), '3/12');
    expect(logic.plan().changes, isEmpty);
    expect(logic.canSave, isFalse);
  });

  test('typing a value back, or clearing a mixed field, is no change', () {
    final one = [
      editedSong(
        1,
        tags: {
          'ALBUM': ['First'],
        },
      ),
    ];
    var draft = const TagDraft().withTyped(TagField.album, 'Second', sameText: 'First');
    expect(draft.texts, {TagField.album: 'Second'});
    draft = draft.withTyped(TagField.album, 'First', sameText: 'First');
    expect(draft.isEmpty, isTrue);
    expect(_logic(one, draft).plan().changes, isEmpty);

    final mixed = const TagDraft().withTyped(TagField.album, '', sameText: null);
    expect(mixed.isEmpty, isTrue);
  });

  test(
    'one value for several songs: only songs that differ change, and the rest already match',
    () {
      final songs = [
        editedSong(
          1,
          tags: {
            'ALBUM': ['Old'],
          },
        ),
        editedSong(
          2,
          tags: {
            'ALBUM': ['New'],
          },
        ),
        editedSong(3),
      ];
      final draft = const TagDraft().withTyped(TagField.album, 'New', sameText: null);
      final plan = _logic(songs, draft).plan();
      expect([for (final c in plan.changes) c.song.songId], [1, 3]);
      expect(plan.changes.first.newTags, {
        'ALBUM': ['New'],
      });
      expect(plan.alreadyMatchCount, 1);
      expect(plan.lines, [
        const TagChangeLine(
          field: TagField.album,
          kind: TagChangeKind.setTo,
          songCount: 2,
          values: ['New'],
        ),
      ]);
    },
  );

  test('clearing a field removes the tag; the line says removed', () {
    final draft = const TagDraft().withTyped(TagField.genre, '', sameText: 'Rock');
    final plan = _logic([
      editedSong(
        1,
        tags: {
          'GENRE': ['Rock'],
        },
      ),
    ], draft).plan();
    expect(plan.changes.single.newTags, {'GENRE': <String>[]});
    expect(plan.lines.single.kind, TagChangeKind.removed);
  });

  test('a year is written as DATE; the same year on a full date is no change', () {
    final songs = [
      editedSong(
        1,
        tags: {
          'DATE': ['2016-05-01'],
        },
      ),
      editedSong(
        2,
        tags: {
          'DATE': ['2015'],
        },
      ),
    ];
    final draft = const TagDraft().withTyped(TagField.year, '2016', sameText: null);
    final plan = _logic(songs, draft).plan();
    expect(plan.changes.single.song.songId, 2);
    expect(plan.changes.single.newTags, {
      'DATE': ['2016'],
    });
  });

  test('a bad year or track number turns Save off', () {
    final songs = [editedSong(1)];
    expect(
      _logic(songs, const TagDraft().withTyped(TagField.year, '20', sameText: '')).canSave,
      isFalse,
    );
    expect(
      _logic(songs, const TagDraft().withTyped(TagField.year, '2028', sameText: '')).hasYearError,
      isTrue,
    );
    final badTrack = const TagDraft().withTyped(TagField.trackNumber, '3/', sameText: '');
    expect(_logic(songs, badTrack).hasTrackNumberError, isTrue);
    expect(_logic(songs, badTrack).canSave, isFalse);
    final goodTrack = const TagDraft().withTyped(TagField.trackNumber, '3/12', sameText: '');
    expect(_logic(songs, goodTrack).plan().changes.single.newTags, {
      'TRACKNUMBER': ['3/12'],
    });
  });

  test('one song: split the artist into names, then join them back', () {
    final song = editedSong(
      1,
      tags: {
        'ARTIST': ['Alpha & Beta'],
      },
    );
    final logic = _logic([song]);
    expect(logic.splitSuggestion(TagField.artist), ['Alpha', 'Beta']);

    final split = const TagDraft().withSplit(TagField.artist, ['Alpha', 'Beta']);
    final afterSplit = _logic([song], split);
    expect(afterSplit.shownNames(TagField.artist), ['Alpha', 'Beta']);
    expect(afterSplit.splitSuggestion(TagField.artist), isNull);
    final plan = afterSplit.plan();
    expect(plan.changes.single.newTags, {
      'ARTIST': ['Alpha', 'Beta'],
    });
    expect(plan.lines.single.kind, TagChangeKind.splitInto);

    // The file had one value, so Join drops the split.
    final joined = split.withJoined(TagField.artist, ['Alpha', 'Beta'], fileHasNames: false);
    expect(joined.isEmpty, isTrue);
  });

  test('Join after the split of a typed name shows the typed name again', () {
    for (final songCount in [1, 3]) {
      final songs = [
        for (var id = 1; id <= songCount; id++)
          editedSong(
            id,
            tags: {
              'ARTIST': ['Unknown singer'],
            },
          ),
      ];
      final typed = const TagDraft().withTyped(
        TagField.artist,
        'Mira Vale & Aoi',
        sameText: 'Unknown singer',
      );
      final split = typed.withSplit(TagField.artist, ['Mira Vale', 'Aoi']);
      final joined = split.withJoined(TagField.artist, ['Mira Vale', 'Aoi'], fileHasNames: false);
      expect(joined, typed);
      expect(_logic(songs, joined).textOf(TagField.artist), 'Mira Vale & Aoi');
      expect(_logic(songs, joined).plan().changes, hasLength(songCount));
      expect(joined.withReverted(TagField.artist).isEmpty, isTrue);
      // Split once more: the same again.
      expect(joined.withSplit(TagField.artist, ['Mira Vale', 'Aoi']), split);
    }
  });

  test('Join after other names than the typed ones joins as without typing', () {
    final split = const TagDraft()
        .withTyped(TagField.artist, 'Mira Vale & Aoi', sameText: 'Unknown singer')
        .withSplit(TagField.artist, ['Mira Vale', 'Aoi'])
        .withSplit(TagField.artist, ['Mira', 'Aoi']);
    expect(split.withJoined(TagField.artist, ['Mira', 'Aoi'], fileHasNames: false).isEmpty, isTrue);
    final joined = split.withJoined(TagField.artist, ['Mira', 'Aoi'], fileHasNames: true);
    expect(joined.texts, {TagField.artist: 'Mira, Aoi'});
    expect(joined.joined, {TagField.artist});
  });

  test('a file with several artists: joined, typed on, split and joined keeps the typed text', () {
    final typed = const TagDraft()
        .withJoined(TagField.artist, ['Alpha', 'Beta'], fileHasNames: true)
        .withTyped(TagField.artist, 'Alpha, Beta & Gamma', sameText: 'Alpha, Beta');
    final names = ['Alpha', 'Beta', 'Gamma'];
    final joined = typed
        .withSplit(TagField.artist, names)
        .withJoined(TagField.artist, names, fileHasNames: true);
    expect(joined, typed);
  });

  test('a file with several artists: Join makes them one name', () {
    final song = editedSong(
      1,
      tags: {
        'ARTIST': ['Alpha', 'Beta'],
      },
    );
    expect(_logic([song]).splitSuggestion(TagField.artist), isNull);
    final draft = const TagDraft().withJoined(TagField.artist, [
      'Alpha',
      'Beta',
    ], fileHasNames: true);
    final logic = _logic([song], draft);
    expect(logic.shownNames(TagField.artist), isNull);
    expect(logic.textOf(TagField.artist), 'Alpha, Beta');
    final plan = logic.plan();
    expect(plan.changes.single.newTags, {
      'ARTIST': ['Alpha, Beta'],
    });
    expect(
      plan.lines.single,
      const TagChangeLine(
        field: TagField.artist,
        kind: TagChangeKind.joined,
        songCount: 1,
        values: ['Alpha, Beta'],
      ),
    );
  });

  test('several songs: "Split each one" splits only songs whose one value holds several names', () {
    final songs = [
      editedSong(
        1,
        tags: {
          'GENRE': ['Rock/Pop'],
        },
      ),
      editedSong(
        2,
        tags: {
          'GENRE': ['Jazz'],
        },
      ),
      editedSong(
        3,
        tags: {
          'GENRE': ['Folk', 'Blues'],
        },
      ),
    ];
    final logic = _logic(songs);
    expect([for (final s in logic.splitEachCandidates(TagField.genre)) s.songId], [1]);
    expect(logic.splitSuggestion(TagField.genre), isNull);

    final draft = const TagDraft().withSplitEach(TagField.genre, isOn: true);
    final plan = _logic(songs, draft).plan();
    expect(plan.changes.single.newTags, {
      'GENRE': ['Rock', 'Pop'],
    });
    expect(
      plan.lines.single,
      const TagChangeLine(field: TagField.genre, kind: TagChangeKind.splitEach, songCount: 1),
    );
    // Typing a genre ends "Split each one".
    expect(draft.withTyped(TagField.genre, 'Rock', sameText: null).splitEach, isEmpty);
  });

  test('the title clean-up is offered for one song only', () {
    final junk = {
      'TITLE': ['Tune (Official Audio)'],
    };
    expect(_logic([editedSong(1, tags: junk)]).titleSuggestion?.cleanTitle, 'Tune');
    expect(_logic([editedSong(1, tags: junk), editedSong(2, tags: junk)]).titleSuggestion, isNull);
  });

  test('split lines come first, then typed values in field order', () {
    final song = editedSong(
      1,
      tags: {
        'ARTIST': ['Alpha & Beta'],
        'TITLE': ['Old'],
      },
    );
    final draft = const TagDraft().withTyped(TagField.title, 'New', sameText: 'Old').withSplit(
      TagField.artist,
      ['Alpha', 'Beta'],
    );
    expect(
      [
        for (final l in _logic([song], draft).plan().lines) l.field,
      ],
      [TagField.artist, TagField.title],
    );
  });

  test('a song whose file could not be read is in the plan, with its database values', () {
    final song = editedSong(
      1,
      tags: {
        'ALBUM': ['Db album'],
      },
      readProblem: unsupported,
    );
    final draft = const TagDraft().withTyped(TagField.album, 'New', sameText: 'Db album');
    expect(_logic([song], draft).plan().changes.single.song.readProblem, unsupported);
  });
}
