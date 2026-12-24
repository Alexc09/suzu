import 'package:flutter/foundation.dart';

import '../../core/shuffle/list_source.dart';
import '../../core/shuffle/shuffle_choice.dart';
import 'key_value_settings.dart';

/// What the app knows about the queue beyond the player's own state, as saved: the list it came
/// from ("Playing from"), the shuffle kind, whether the list is the whole library, the list's own
/// order and the songs added with Play next.
@immutable
class SavedPlaybackSession {
  const SavedPlaybackSession({
    required this.listName,
    this.shuffleKind = ShuffleKind.off,
    this.isWholeLibrary = false,
    this.listSongIds = const [],
    this.addedByYouSongIds = const [],
    this.addedToEndSongIds = const [],
    this.addedByYouCopyNumbers = const [],
    this.addedToEndCopyNumbers = const [],
    this.source = ListSource.other,
    this.listId,
    this.listKey,
  });

  final String listName;
  final ShuffleKind shuffleKind;
  final bool isWholeLibrary;
  final List<int> listSongIds;
  final List<int> addedByYouSongIds;

  /// Songs added with Add to end of queue (optional: older saves have none).
  final List<int> addedToEndSongIds;

  /// Which copy of each song of [addedByYouSongIds] it is, for a queue that holds a song more than
  /// once (optional: older saves have none).
  final List<int> addedByYouCopyNumbers;

  /// As [addedByYouCopyNumbers], for [addedToEndSongIds].
  final List<int> addedToEndCopyNumbers;

  /// The kind of list (optional: older saves read as [ListSource.other]).
  final ListSource source;

  /// Which playlist, smart playlist or mix it is (optional: older saves have none).
  final int? listId;

  /// Which label, chord progression, or neighbourhood or walk of the music map it is (optional:
  /// older saves have none).
  final String? listKey;
}

/// Keeps the playback session across app restarts. The queue itself lives in the Kotlin playback
/// service, which outlives the Flutter side; without this, "Playing from" was empty after the
/// app came back (2026-12-06). It belongs to this phone's queue, so a backup never holds it
/// (lib/features/settings/backup/per_phone_settings.dart).
class PlaybackSessionStore {
  PlaybackSessionStore(this._settings);

  final KeyValueSettings _settings;

  static const String sessionKey = 'player.session';

  static const String _listNameField = 'listName';
  static const String _shuffleKindField = 'shuffleKind';
  static const String _isWholeLibraryField = 'isWholeLibrary';
  static const String _listSongIdsField = 'listSongIds';
  static const String _addedByYouSongIdsField = 'addedByYouSongIds';
  static const String _addedToEndSongIdsField = 'addedToEndSongIds';
  static const String _addedByYouCopyNumbersField = 'addedByYouCopyNumbers';
  static const String _addedToEndCopyNumbersField = 'addedToEndCopyNumbers';
  static const String _sourceField = 'source';
  static const String _listIdField = 'listId';
  static const String _listKeyField = 'listKey';

  /// The saved session, or null when none is saved or it is damaged. An unknown shuffle kind
  /// reads as off and wrong-type ids are skipped.
  Future<SavedPlaybackSession?> read() async {
    final saved = await _settings.read(sessionKey);
    if (saved is! Map) return null;
    final listName = saved[_listNameField];
    if (listName is! String) return null;
    final shuffleKindName = saved[_shuffleKindField];
    final isWholeLibrary = saved[_isWholeLibraryField];
    final listId = saved[_listIdField];
    final listKey = saved[_listKeyField];
    return SavedPlaybackSession(
      listName: listName,
      shuffleKind:
          ShuffleKind.values.where((kind) => kind.name == shuffleKindName).firstOrNull ??
          ShuffleKind.off,
      isWholeLibrary: isWholeLibrary is bool && isWholeLibrary,
      listSongIds: _intsOf(saved[_listSongIdsField]),
      addedByYouSongIds: _intsOf(saved[_addedByYouSongIdsField]),
      addedToEndSongIds: _intsOf(saved[_addedToEndSongIdsField]),
      addedByYouCopyNumbers: _intsOf(saved[_addedByYouCopyNumbersField]),
      addedToEndCopyNumbers: _intsOf(saved[_addedToEndCopyNumbersField]),
      source:
          ListSource.values.where((kind) => kind.name == saved[_sourceField]).firstOrNull ??
          ListSource.other,
      listId: listId is int ? listId : null,
      listKey: listKey is String ? listKey : null,
    );
  }

  /// Saves [session]; null forgets the saved one.
  Future<void> save(SavedPlaybackSession? session) => _settings.write(
    sessionKey,
    session == null
        ? null
        : {
            _listNameField: session.listName,
            _shuffleKindField: session.shuffleKind.name,
            _isWholeLibraryField: session.isWholeLibrary,
            _listSongIdsField: session.listSongIds,
            _addedByYouSongIdsField: session.addedByYouSongIds,
            _addedToEndSongIdsField: session.addedToEndSongIds,
            _addedByYouCopyNumbersField: session.addedByYouCopyNumbers,
            _addedToEndCopyNumbersField: session.addedToEndCopyNumbers,
            _sourceField: session.source.name,
            _listIdField: ?session.listId,
            _listKeyField: ?session.listKey,
          },
  );

  static List<int> _intsOf(Object? value) => value is List
      ? [
          for (final item in value)
            if (item is int) item,
        ]
      : const [];
}
