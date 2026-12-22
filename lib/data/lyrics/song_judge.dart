import 'lrclib_record.dart';
import 'lyrics_config.dart';
import 'lyrics_models.dart';
import 'title_match.dart';
import 'title_parts.dart';
import 'title_readings.dart';

/// Judges the records LRCLIB's answers hold for one song, one answer after the other.
class SongJudge {
  SongJudge({
    required this._track,
    required this._artist,
    required this._readings,
    required this._maxTimedGapSec,
    required this._config,
  });

  final LyricsTrack _track;

  /// The artist tag; empty when there is none.
  final String _artist;
  final List<TitleReading> _readings;
  final int _maxTimedGapSec;
  final LyricsTitlesConfig _config;

  /// The song names of every record so far.
  final List<Set<String>> _songNames = [];

  /// Whether instrumental records have the song's name and length, but nothing more speaks for
  /// them: a sung song may have them too, so the search goes on.
  bool get isMaybeInstrumental => _isMaybeInstrumental;
  bool _isMaybeInstrumental = false;

  /// The record in [answer] that is the song, or null.
  TitleMatch? pick(List<LrclibRecord> answer) {
    final records = [
      for (final record in answer)
        if (record.hasLyrics || record.isInstrumental) record,
    ];
    final best = _bestOf(records);
    if (best == null) return null;
    if (best.isByNameAlone && best.record.isInstrumental) {
      _isMaybeInstrumental = true;
      return null;
    }
    return best;
  }

  TitleMatch? _bestOf(List<LrclibRecord> records) {
    _songNames.addAll(records.map((record) => songNamesOf(record, _config)));
    for (final reading in _readings) {
      if (_songNames.any((songs) => isSameSong(reading.uncutNames, songs))) continue;
      final match = _bestTagged(records, reading.parts) ?? bestTitleMatch(
        records,
        reading.parts,
        artist: _artist,
        folder: folderKey(_track.album, _config),
        durationMs: _track.durationMs,
        maxTimedGapSec: _maxTimedGapSec,
        config: _config,
      );
      if (match != null) return match;
    }
    return null;
  }

  /// The record by the tagged artist, of the song's length, that is closest to its tags.
  TitleMatch? _bestTagged(List<LrclibRecord> records, TitleParts title) {
    if (_artist.isEmpty) return null;
    final sameTitle = [
      for (final record in records)
        if (hasSameTitle(record, title, _config)) record,
    ];
    final best = bestSearchMatch(sameTitle, _track, maxDurationDifferenceSec: _maxTimedGapSec);
    if (best == null) return null;
    final record = inOriginalScript(best, sameTitle, _config);
    return (record: record, timesFit: true, isByNameAlone: false);
  }
}
