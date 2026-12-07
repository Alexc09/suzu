import 'dart:math';

import 'package:collection/collection.dart';
import 'package:yaml/yaml.dart';

/// The only Lyricsfile version this app reads; the format says other versions must not be
/// read as this one.
const _supportedVersion = '1.0';

/// Longest Lyricsfile read, in characters. Real ones with word times are under 20,000; the
/// limit only stops a broken or hostile answer from keeping the phone busy.
const maxLyricsfileLength = 256 * 1024;

/// The longest time `[mmm:ss.xxx]` can hold: 999 minutes, 59.999 seconds.
const _maxTimeMs = 1000 * Duration.millisecondsPerMinute - 1;

final _lineBreaks = RegExp(r'[\r\n]+');

/// Lyrics text that `parseLrc` would take for a time: `[01:23]`, `<01:23.45>`.
final _timeLikeText = RegExp(r'[\[<]\s*(\d{1,3}:\d{1,2}(?:[.:]\d{1,3})?)\s*[\]>]');

/// Turns a Lyricsfile (LRCLIB's YAML lyrics format, version 1.0) with word times into enhanced
/// LRC with millisecond times, which `parseLrc` reads and the lyrics cache stores:
/// `[00:01.200]<00:01.200>Hello <00:01.900>world<00:02.800>`.
///
/// Null when it gives no word times: broken YAML, another version, a line without a valid text
/// or start, no line with usable words, or a document over [maxLyricsfileLength] (with
/// its YAML aliases written out). Never throws, but the yaml package can take minutes for a
/// hostile document (deeply nested brackets), so run it with a deadline.
///
/// - A line keeps its words only when they are valid and, in time order, joined give the
///   line's text (spaces at the ends aside). Otherwise the line stays, with its line time only.
/// - The time after the last word is the line's `end_ms`, else the last word's. It is left out
///   when an earlier line is still sung then, so no instrumental gap is shown over singing.
/// - Lines with the same start stay in file order, 1 ms apart. In LRC the second would be the
///   first one's translation and a third would be lost, but a Lyricsfile has no translations:
///   these are sung lines (real LRCLIB records have them).
/// - Line breaks inside a text become spaces, and a time written in the lyrics (`[01:23]`)
///   gets round brackets, so neither is read as LRC.
/// - `offset_ms` is ignored: the format does not say yet how to apply it.
String? lyricsfileToEnhancedLrc(String lyricsfile) {
  if (lyricsfile.length > maxLyricsfileLength) return null;
  final lines = _readLines(lyricsfile);
  if (lines == null || !lines.any((line) => line.words.isNotEmpty)) return null;
  mergeSort(lines, compare: (a, b) => a.startMs.compareTo(b.startMs));

  final lrc = StringBuffer();
  var latestEndMs = 0;
  var previousStartMs = -1;
  for (final line in lines) {
    final sharesStart = line.startMs <= previousStartMs;
    // Moved 1 ms on, an empty line would end the sung line it shares its start with.
    if (sharesStart && line.text.trim().isEmpty) continue;
    final startMs = sharesStart ? previousStartMs + 1 : line.startMs;
    previousStartMs = startMs;
    lrc.write('[${_time(startMs)}]');
    if (line.words.isEmpty) {
      lrc.write(_withoutTimeTags(line.text));
    } else {
      for (final word in line.words) {
        lrc.write('<${_time(word.startMs)}>${_withoutTimeTags(word.text)}');
      }
      final endMs = line.endMs;
      if (endMs != null && endMs >= line.words.last.startMs && endMs >= latestEndMs) {
        lrc.write('<${_time(endMs)}>');
      }
    }
    lrc.write('\n');
    latestEndMs = max(latestEndMs, line.endMs ?? 0);
  }
  return lrc.toString();
}

/// How much lyrics may still be read. YAML aliases let a short document repeat one list of
/// words thousands of times, so every line and word is counted as it is read, kept or not.
class _ReadingBudget {
  /// What a time tag adds to the LRC: `<mmm:ss.xxx>`.
  static const _timeTagLength = 12;

  int _charactersLeft = maxLyricsfileLength;
  bool get isSpent => _charactersLeft < 0;

  void spend(String text) => _charactersLeft -= text.length + _timeTagLength;
}

typedef _Word = ({String text, int startMs, int? endMs});
typedef _Line = ({String text, int startMs, int? endMs, List<_Word> words});

/// Every line of the document, or null when the document or one of its lines is not valid, or
/// it holds too much (the caller then uses the record's other lyrics, which have every line).
List<_Line>? _readLines(String lyricsfile) {
  final Object? document;
  try {
    document = loadYaml(lyricsfile);
  } on Object {
    // Besides YamlException, deep nesting overflows the stack. Whatever the parser could
    // not read, the record's other lyrics are used instead.
    return null;
  }
  if (document is! Map || document['version'] != _supportedVersion) return null;
  final yamlLines = document['lines'];
  if (yamlLines is! List) return null;
  final budget = _ReadingBudget();
  final lines = <_Line>[];
  for (final yamlLine in yamlLines) {
    final timed = _timedText(yamlLine);
    if (timed == null) return null;
    budget.spend(timed.text);
    final words = _wordsOf((yamlLine as Map)['words'], timed.text, budget);
    if (budget.isSpent) return null;
    lines.add((
      text: timed.text,
      startMs: timed.startMs,
      endMs: timed.endMs ?? words.lastOrNull?.endMs,
      words: words,
    ));
  }
  return lines;
}

/// The words in time order, or none when they can't be used for a line with [lineText].
List<_Word> _wordsOf(Object? yamlWords, String lineText, _ReadingBudget budget) {
  if (yamlWords is! List) return const [];
  final words = <_Word>[];
  for (final yamlWord in yamlWords) {
    final word = _timedText(yamlWord);
    if (word == null) return const [];
    budget.spend(word.text);
    if (budget.isSpent) return const [];
    // A time tag without text after it would be read as the line's end.
    if (word.text.isNotEmpty) words.add(word);
  }
  mergeSort(words, compare: (a, b) => a.startMs.compareTo(b.startMs));
  if (words.map((word) => word.text).join().trim() != lineText.trim()) return const [];
  bool isBlank(_Word word) => word.text.trim().isEmpty;
  while (words.isNotEmpty && isBlank(words.first)) {
    words.removeAt(0);
  }
  while (words.isNotEmpty && isBlank(words.last)) {
    words.removeLast();
  }
  return words;
}

/// The fields lines and words share; null when the text or start is missing or not valid. An
/// end that is not valid counts as missing.
_Word? _timedText(Object? yaml) {
  if (yaml is! Map) return null;
  final text = yaml['text'];
  final startMs = yaml['start_ms'];
  final endMs = yaml['end_ms'];
  if (text is! String || !_isTime(startMs)) return null;
  return (
    text: text.replaceAll(_lineBreaks, ' '),
    startMs: startMs as int,
    endMs: _isTime(endMs) && (endMs as int) >= startMs ? endMs : null,
  );
}

bool _isTime(Object? value) => value is int && value >= 0 && value <= _maxTimeMs;

String _withoutTimeTags(String text) =>
    text.replaceAllMapped(_timeLikeText, (match) => '(${match[1]})');

/// `mm:ss.xxx`.
String _time(int timeMs) {
  final time = Duration(milliseconds: timeMs);
  String padded(int value, int width) => value.toString().padLeft(width, '0');
  return '${padded(time.inMinutes, 2)}:${padded(time.inSeconds % 60, 2)}'
      '.${padded(timeMs % 1000, 3)}';
}
