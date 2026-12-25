import 'package:flutter/foundation.dart';

import 'lyrics_config.dart';
import 'lyrics_limits.dart';
import 'lyrics_models.dart';
import 'lyricsfile_converter.dart';
import 'word_times_check.dart';

/// No song, artist or album name is longer than this. Reading a name takes time that grows with the
/// square of its length, and anyone can publish a record or rename a file.
const int _longestName = 300;

/// The start of [name], at most [_longestName] letters.
String shortenedName(String name) => name.length <= _longestName
    ? name
    : String.fromCharCodes(name.runes.take(_longestName));

/// One LRCLIB lyrics record (https://lrclib.net/docs › Lyrics record fields), only the fields
/// this app reads.
@immutable
class LrclibRecord {
  const LrclibRecord({
    required this.id,
    required this.trackName,
    required this.artistName,
    required this.albumName,
    required this.durationSec,
    required this.isInstrumental,
    this.plainLyrics,
    this.syncedLyrics,
    this.wordSyncedLyrics,
  });

  final int id;
  final String trackName;
  final String artistName;
  final String albumName;

  /// Null when LRCLIB sent no usable duration.
  final double? durationSec;
  final bool isInstrumental;
  final String? plainLyrics;
  final String? syncedLyrics;

  /// Enhanced LRC made from the record's `lyricsfile`; null unless that has usable word times
  /// that agree with [syncedLyrics].
  final String? wordSyncedLyrics;

  bool get hasWordSyncedLyrics => !isInstrumental && _hasText(wordSyncedLyrics);
  bool get hasSyncedLyrics =>
      hasWordSyncedLyrics || (!isInstrumental && _hasText(syncedLyrics));
  bool get hasLyrics => hasSyncedLyrics || (!isInstrumental && _hasText(plainLyrics));

  /// Whether [fromJson] has a Lyricsfile to convert for [json], which is slow (see
  /// `LrclibClient`).
  static bool hasLyricsfileToConvert(Object? json) =>
      json is Map<String, Object?> && json['hasWordSync'] == true && json['lyricsfile'] is String;

  /// Reads one record, without its Lyricsfile unless [readsLyricsfile]. [config] says when its
  /// word times disagree with its line times. Null when [json] is not a record (a broken answer).
  static LrclibRecord? fromJson(
    Object? json, {
    bool readsLyricsfile = true,
    LrclibConfig config = const LrclibConfig(),
  }) {
    if (json is! Map<String, Object?>) return null;
    final id = json['id'];
    if (id is! int) return null;
    final duration = json['duration'];
    final plainLyrics = _words(json['plainLyrics'], config);
    final syncedLyrics = _words(json['syncedLyrics'], config);
    return LrclibRecord(
      id: id,
      trackName: _name(json['trackName'] ?? json['name']),
      artistName: _name(json['artistName']),
      albumName: _name(json['albumName']),
      durationSec: duration is num ? duration.toDouble() : null,
      isInstrumental: json['instrumental'] == true,
      plainLyrics: plainLyrics,
      syncedLyrics: syncedLyrics,
      wordSyncedLyrics: readsLyricsfile && hasLyricsfileToConvert(json)
          ? _usableWordTimes(json['lyricsfile']! as String, syncedLyrics, config)
          : null,
    );
  }

  static String? _usableWordTimes(String lyricsfile, String? syncedLyrics, LrclibConfig config) {
    final wordSynced = lyricsfileToEnhancedLrc(lyricsfile);
    if (wordSynced == null) return null;
    final agrees = wordTimesAgreeWithLineTimes(
      wordSynced,
      syncedLyrics,
      maxDifferenceMs: config.wordTimesMaxDifferenceMs,
      maxFarLinesShare: config.wordTimesMaxFarLinesShare,
    );
    return agrees ? wordSynced : null;
  }

  /// [lyrics], or null when they are over [maxLyricsLength] or only say who made the song
  /// ("Artist: …", "Title: …").
  static String? _words(Object? lyrics, LrclibConfig config) {
    if (lyrics is! String || lyrics.length > maxLyricsLength) return null;
    if (lyrics.length > _longestCredits) return lyrics;
    final lines = [
      for (final line in lyrics.split('\n'))
        if (line.replaceAll(_lrcTime, '').trim() case final text when text.isNotEmpty) text,
    ];
    bool isCredit(String line) {
      final label = _label.firstMatch(line)?[1];
      return label != null && config.creditLabels.contains(label.trim().toLowerCase());
    }
    return lines.isNotEmpty && lines.every(isCredit) ? null : lyrics;
  }

  /// Credits are a few short lines; a longer text has words.
  static const int _longestCredits = 1000;

  static final _lrcTime = RegExp(r'\[[^\[\]]*\]|<[^<>]*>');
  static final _label = RegExp('^([^:：]+)[:：]');

  static String _name(Object? value) => value is String ? shortenedName(value) : '';
  static bool _hasText(String? text) => text != null && text.trim().isNotEmpty;
}

/// The best search result for [track], or null when none is close enough. It ranks more than it
/// checks: "Home" and "Coming Home" are close here, so [records] must have the song's title already
/// (`hasSameTitle` in `title_match.dart`). Rules:
/// - the title must be close (same words after [matchKey], or the words of one in a row in the other);
/// - when the song has an artist, the artist must be close the same way;
/// - when both lengths are known, they may differ by at most [maxDurationDifferenceSec];
/// - records with lyrics beat instrumental ones, synced beats plain, then the closer title and
///   artist, then word times, then the closer length, then the lower LRCLIB id (so the pick
///   never changes between runs).
LrclibRecord? bestSearchMatch(
  List<LrclibRecord> records,
  LyricsTrack track, {
  required int maxDurationDifferenceSec,
}) {
  final title = matchKey(track.title);
  final artist = matchKey(track.artist);
  final songSec = track.durationMs / 1000;
  final candidates = <({LrclibRecord record, int closeness, double durationGap})>[];
  for (final record in records) {
    final titleScore = _closeness(title, matchKey(record.trackName));
    final artistScore = artist.isEmpty ? 1 : _closeness(artist, matchKey(record.artistName));
    if (titleScore == 0 || artistScore == 0) continue;
    final recordSec = record.durationSec;
    final durationGap = recordSec == null || songSec <= 0 ? 0.0 : (recordSec - songSec).abs();
    if (durationGap > maxDurationDifferenceSec) continue;
    candidates.add((
      record: record,
      closeness: titleScore + artistScore,
      durationGap: durationGap,
    ));
  }
  if (candidates.isEmpty) return null;
  candidates.sort((a, b) {
    int byFlag(bool Function(LrclibRecord) flag) =>
        (flag(b.record) ? 1 : 0) - (flag(a.record) ? 1 : 0);
    for (final order in [
      byFlag((r) => r.hasLyrics),
      byFlag((r) => r.hasSyncedLyrics),
      b.closeness - a.closeness,
      byFlag((r) => r.hasWordSyncedLyrics),
      a.durationGap.compareTo(b.durationGap),
      a.record.id.compareTo(b.record.id),
    ]) {
      if (order != 0) return order;
    }
    return 0;
  });
  return candidates.first.record;
}

/// 2 for the same words, 1 when the words of one appear in a row in the other ("song" in
/// "song live version", never "go" in "gone"), 0 for no match.
int _closeness(String wanted, String found) {
  if (wanted.isEmpty || found.isEmpty) return 0;
  if (wanted == found) return 2;
  final paddedWanted = ' $wanted ';
  final paddedFound = ' $found ';
  return paddedWanted.contains(paddedFound) || paddedFound.contains(paddedWanted) ? 1 : 0;
}

final _bracketed = RegExp(r'\([^()]*\)|\[[^\[\]]*\]|【[^【】]*】|（[^（）]*）');
final _notLetterOrDigit = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

/// A title or artist reduced for comparing: lower case, bracketed parts ("(Live)", "[2010
/// Remaster]") removed, punctuation turned into single spaces.
String matchKey(String name) {
  final lower = name.toLowerCase();
  final withoutBrackets = lower.replaceAll(_bracketed, ' ');
  final key = withoutBrackets.replaceAll(_notLetterOrDigit, ' ').trim();
  // A name that is only brackets or symbols keeps its words instead of becoming empty.
  return key.isNotEmpty ? key : lower.replaceAll(_notLetterOrDigit, ' ').trim();
}
