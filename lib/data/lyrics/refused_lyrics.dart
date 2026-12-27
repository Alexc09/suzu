import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import 'lrclib_record.dart';

/// Lyrics of LRCLIB that the user called wrong for a song.
@immutable
class RefusedLyrics {
  const RefusedLyrics({required this.lrclibId, required this.wordsHash});

  /// For lyrics [text] as they were saved. [lrclibId] is null when it was not saved with them, as
  /// in files from before "Wrong lyrics".
  RefusedLyrics.of({required this.lrclibId, required String text}) : wordsHash = _hashOf(text);

  final int? lrclibId;

  /// Of the words alone: LRCLIB often has the same lyrics several times, with other times. Null when
  /// the text has no words.
  final String? wordsHash;

  static RefusedLyrics? fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final id = json['id'];
    final words = json['words'];
    if (id is! int? || words is! String?) return null;
    return RefusedLyrics(lrclibId: id, wordsHash: words);
  }

  Map<String, Object?> toJson() => {'id': ?lrclibId, 'words': ?wordsHash};

  /// Whether [record] has lyrics that are in [refused].
  static bool isIn(LrclibRecord record, List<RefusedLyrics> refused) {
    if (refused.isEmpty) return false;
    final hashes = {
      for (final text in [record.plainLyrics, record.syncedLyrics, record.wordSyncedLyrics])
        if (text != null) ?_hashOf(text),
    };
    return refused.any(
      (lyrics) => lyrics.lrclibId == record.id || hashes.contains(lyrics.wordsHash),
    );
  }

  static final _times = RegExp(r'\[[^\[\]]*\]|<[^<>]*>');
  static final _notLetterOrDigit = RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true);

  static String? _hashOf(String text) {
    final words = text.replaceAll(_times, '').replaceAll(_notLetterOrDigit, '').toLowerCase();
    return words.isEmpty ? null : sha1.convert(utf8.encode(words)).toString();
  }

  @override
  bool operator ==(Object other) =>
      other is RefusedLyrics && other.lrclibId == lrclibId && other.wordsHash == wordsHash;

  @override
  int get hashCode => Object.hash(lrclibId, wordsHash);
}
