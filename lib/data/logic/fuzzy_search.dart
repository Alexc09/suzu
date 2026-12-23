import 'dart:typed_data';

import '../config/tuning.dart';
import 'romaji_kana.dart';
import 'search.dart' show SearchKind, joinedPattern;
import 'search_fold.dart';
import 'typo_distance.dart';

/// The Search tab's forgiving search (spec §6.6). Every typed word must match a word of some
/// field; per word the best match counts:
/// - a word start (the field's start scores more), then a match inside a word, then a word one
///   typo away ([SearchTuning.typoMaxEdits], words of [SearchTuning.typoMinWordLength]+ letters);
/// - romaji also matches as kana ("hotaru" → ほたる), Korean initial consonants match whole
///   syllables ("ㅅㄹ" → 사랑), and a Korean last syllable still being typed matches ("사라" or
///   "살" → 사랑);
/// - a word that is nowhere as typed also matches a title or name with other spaces or signs in it
///   ("hiphop" → Hip Hop, "kpop" → K-pop), but no lyric line: there are too many;
/// - matches in the main field (title, name, lyric line) get [SearchTuning.titleBonus]; folder
///   matches score [SearchTuning.folderWeight] as much.
/// Results: all words at a word start first, then inside a word, then typo matches; then by
/// count, by score, and by main text.
///
/// Speed: each distinct word of the library is folded once and kept with where it occurs, so a
/// query checks every distinct word once (typo checks only after a cheap letter-set check), not
/// every song.

/// What part of a result a field is.
enum SearchFieldRole {
  /// The title, or the name of an artist, album, playlist or label, or a lyric line.
  main,

  /// A song's artist or album.
  other,

  /// A song's folder name.
  folder,
}

class SearchField {
  const SearchField(this.text, this.role);
  final String text;
  final SearchFieldRole role;
}

/// One thing the Search tab can find.
class SearchDoc {
  const SearchDoc({
    required this.kind,
    required this.key,
    required this.fields,
    this.count = 0,
    this.songId,
    this.startMs,
  });

  final SearchKind kind;

  /// Identifies the result for the caller (see `search_engine.dart`).
  final String key;

  /// The main field first.
  final List<SearchField> fields;

  /// Orders equally good matches (songs in an album …).
  final int count;

  /// For a lyric line: its song, and where the line starts (null when the lyrics have no times).
  final int? songId;
  final int? startMs;

  String get mainText => fields.first.text;
}

/// How a result matched, best first.
enum MatchStep { wordStart, insideWord, typo }

/// Where one typed word matched: a range of the folded field text ([foldForMatching]).
class FieldMatch {
  const FieldMatch(this.field, this.start, this.end);
  final int field;
  final int start;
  final int end;
}

class FuzzyHit {
  const FuzzyHit({
    required this.doc,
    required this.step,
    required this.score,
    required this.matches,
    required this.fixes,
  });

  final SearchDoc doc;

  /// The worst step over the typed words.
  final MatchStep step;
  final double score;

  /// One per typed word.
  final List<FieldMatch> matches;

  /// Per typed word: the word it was read as when a typo was forgiven, else null.
  final List<String?> fixes;

  bool get usedTypo => fixes.any((fix) => fix != null);
}

/// The typed words, folded as the index folds its text.
List<String> searchWords(String query) {
  final folded = foldForMatching(query).text;
  return folded.isEmpty ? const [] : folded.split(' ');
}

class FuzzySearchIndex {
  FuzzySearchIndex(List<SearchDoc> docs, this._tuning) : _docs = docs {
    final ids = <String, int>{};
    final postings = <List<int>>[];
    for (var d = 0; d < docs.length; d++) {
      final fields = docs[d].fields;
      for (var f = 0; f < fields.length; f++) {
        final folded = foldForMatching(fields[f].text).text;
        if (folded.isEmpty) continue;
        var start = 0;
        for (final word in folded.split(' ')) {
          final id = ids.putIfAbsent(word, () {
            _words.add(word);
            postings.add(<int>[]);
            return _words.length - 1;
          });
          postings[id]
            ..add(d)
            ..add(f)
            ..add(start);
          start += word.length + 1;
        }
      }
    }
    _postings = [for (final p in postings) Int32List.fromList(p)];
    _letterSets = [for (final word in _words) _letterSet(word)];
    final mainTexts = _mainTexts = [
      for (final doc in docs) foldForMatching(doc.mainText).text,
    ];
    final byText = List<int>.generate(docs.length, (d) => d)
      ..sort((a, b) => mainTexts[a].compareTo(mainTexts[b]));
    _textRank = Int32List(docs.length);
    for (var rank = 0; rank < byText.length; rank++) {
      _textRank[byText[rank]] = rank;
    }
  }

  final List<SearchDoc> _docs;
  final SearchTuning _tuning;
  final List<String> _words = [];
  late final List<String> _mainTexts;

  /// Per distinct word: (doc, field, start of the word in the folded field) triples.
  late final List<Int32List> _postings;
  late final List<int> _letterSets;
  late final Int32List _textRank;
  late final List<String?> _choseong = [
    for (final word in _words) choseongOf(word),
  ];

  int get docCount => _docs.length;

  /// Every doc that matches all words of [query], best first; at most [limit] when given.
  List<FuzzyHit> search(String query, {int? limit}) {
    final words = searchWords(query);
    if (words.isEmpty) return const [];
    Map<int, List<_WordHit>>? found;
    for (var w = 0; w < words.length; w++) {
      final hits = _matchWord(_WordMatcher(words[w], _tuning), found);
      if (found == null) {
        found = {
          for (final e in hits.entries) e.key: [e.value],
        };
      } else {
        found.removeWhere((doc, _) => !hits.containsKey(doc));
        for (final MapEntry(key: doc, value: list) in found.entries) {
          list.add(hits[doc]!);
        }
      }
      if (found.isEmpty) return const [];
    }
    final results = [
      for (final MapEntry(key: doc, value: list) in found!.entries)
        (doc, _hitOf(doc, list)),
    ];
    results.sort(_compare);
    final count = limit == null || results.length <= limit
        ? results.length
        : limit;
    return [for (var i = 0; i < count; i++) results[i].$2];
  }

  int _compare((int, FuzzyHit) a, (int, FuzzyHit) b) {
    final (aDoc, aHit) = a;
    final (bDoc, bHit) = b;
    final byStep = aHit.step.index.compareTo(bHit.step.index);
    if (byStep != 0) return byStep;
    final byCount = bHit.doc.count.compareTo(aHit.doc.count);
    if (byCount != 0) return byCount;
    final byScore = bHit.score.compareTo(aHit.score);
    if (byScore != 0) return byScore;
    final byText = _textRank[aDoc].compareTo(_textRank[bDoc]);
    return byText != 0 ? byText : aHit.doc.key.compareTo(bHit.doc.key);
  }

  FuzzyHit _hitOf(int doc, List<_WordHit> words) {
    var step = MatchStep.wordStart;
    var score = 0.0;
    for (final word in words) {
      if (word.step.index > step.index) step = word.step;
      score += word.score;
    }
    return FuzzyHit(
      doc: _docs[doc],
      step: step,
      score: score,
      matches: [
        for (final word in words) FieldMatch(word.field, word.start, word.end),
      ],
      fixes: [for (final word in words) word.fix],
    );
  }

  /// The best match of one typed word in each doc (only docs in [only] when given).
  Map<int, _WordHit> _matchWord(
    _WordMatcher matcher,
    Map<int, List<_WordHit>>? only,
  ) {
    final best = <int, _WordHit>{};
    final t = _tuning;
    for (var v = 0; v < _words.length; v++) {
      final match = matcher.match(
        _words[v],
        _letterSets[v],
        matcher.isChoseong ? _choseong[v] : null,
      );
      if (match == null) continue;
      final postings = _postings[v];
      for (var p = 0; p < postings.length; p += 3) {
        final doc = postings[p];
        if (only != null && !only.containsKey(doc)) continue;
        final field = postings[p + 1];
        final wordStart = postings[p + 2];
        final role = _docs[doc].fields[field].role;
        final base = switch (match.kind) {
          _MatchKind.wordStart =>
            wordStart == 0 ? t.scoreFieldStart : t.scoreWordStart,
          _MatchKind.insideWord => t.scoreInsideWord,
          _MatchKind.typoWord => t.scoreTypoWord,
          _MatchKind.typoWordStart => t.scoreTypoWordStart,
        };
        final score =
            base * (role == SearchFieldRole.folder ? t.folderWeight : 1) +
            (role == SearchFieldRole.main ? t.titleBonus : 0);
        final step = switch (match.kind) {
          _MatchKind.wordStart => MatchStep.wordStart,
          _MatchKind.insideWord => MatchStep.insideWord,
          _ => MatchStep.typo,
        };
        final current = best[doc];
        if (current != null &&
            (current.step.index < step.index ||
                (current.step == step && current.score >= score))) {
          continue;
        }
        best[doc] = _WordHit(
          step,
          score,
          field,
          wordStart + match.offset,
          wordStart + match.offset + match.length,
          match.fix,
        );
      }
    }
    if (best.values.every((hit) => hit.step == MatchStep.typo)) {
      _addJoined(matcher.word, only, best);
    }
    return best;
  }

  /// Adds the docs whose title or name has the letters of [word] with other spaces between them.
  void _addJoined(
    String word,
    Map<int, List<_WordHit>>? only,
    Map<int, _WordHit> best,
  ) {
    final pattern = joinedPattern(word);
    if (pattern == null) return;
    for (final doc in only?.keys ?? Iterable<int>.generate(_docs.length)) {
      if (_docs[doc].kind == SearchKind.lyric) continue;
      final match = pattern.firstMatch(_mainTexts[doc]);
      if (match == null) continue;
      best[doc] = _WordHit(
        MatchStep.wordStart,
        (match.start == 0 ? _tuning.scoreFieldStart : _tuning.scoreWordStart) +
            _tuning.titleBonus,
        0,
        match.start,
        match.end,
        null,
      );
    }
  }
}

enum _MatchKind { wordStart, insideWord, typoWord, typoWordStart }

class _VocabMatch {
  const _VocabMatch(this.kind, this.offset, this.length, [this.fix]);
  final _MatchKind kind;
  final int offset;
  final int length;
  final String? fix;
}

class _WordHit {
  const _WordHit(
    this.step,
    this.score,
    this.field,
    this.start,
    this.end,
    this.fix,
  );
  final MatchStep step;
  final double score;
  final int field;
  final int start;
  final int end;
  final String? fix;
}

/// Matches one typed word against the library's distinct words.
class _WordMatcher {
  _WordMatcher(this.word, SearchTuning tuning)
    : isChoseong = isChoseongWord(word),
      _maxEdits = tuning.typoMaxEdits,
      _minPrefix = tuning.typoMinPrefixLength,
      _letters = _letterSet(word) {
    final kana = romajiToHiragana(word);
    _forms = [word, if (kana != null && kana != word) kana];
    _forgivesTypos =
        !isChoseong && _maxEdits > 0 && word.length >= tuning.typoMinWordLength;
  }

  final String word;
  final bool isChoseong;
  final int _maxEdits;
  final int _minPrefix;
  final int _letters;
  late final List<String> _forms;
  late final bool _forgivesTypos;

  _VocabMatch? match(String vocab, int vocabLetters, String? choseong) {
    _VocabMatch? best;
    for (final form in _forms) {
      final found = _find(vocab, form);
      if (found != null && (best == null || found.offset == 0)) best = found;
      if (best?.offset == 0) return best;
    }
    if (choseong != null) {
      final at = choseong.indexOf(word);
      if (at == 0) return _VocabMatch(_MatchKind.wordStart, 0, word.length);
      if (at > 0) {
        best ??= _VocabMatch(_MatchKind.insideWord, at, word.length);
      }
    }
    if (best != null || !_forgivesTypos) return best;
    // Every letter but [_maxEdits] of the typed word must be in the vocabulary word.
    if (_bitCount(_letters & ~vocabLetters) > _maxEdits) return null;
    final length = word.length;
    if ((vocab.length - length).abs() <= _maxEdits &&
        isWithinTypos(word, vocab, _maxEdits)) {
      return _VocabMatch(_MatchKind.typoWord, 0, vocab.length, vocab);
    }
    for (var k = length - _maxEdits; k <= length + _maxEdits; k++) {
      if (k < _minPrefix || k >= vocab.length) continue;
      if (isWithinTypos(word, vocab.substring(0, k), _maxEdits)) {
        return _VocabMatch(_MatchKind.typoWordStart, 0, k, vocab);
      }
    }
    return null;
  }

  /// [form] in [vocab], a word start first. A Korean last syllable also matches when still
  /// being typed: "라" finds 랑, and "살" finds 사랑 (ㄹ moves to the next syllable).
  static _VocabMatch? _find(String vocab, String form) {
    final last = form.codeUnitAt(form.length - 1);
    if (!isHangulSyllable(last)) {
      if (vocab.startsWith(form)) {
        return _VocabMatch(_MatchKind.wordStart, 0, form.length);
      }
      final at = vocab.indexOf(form);
      return at < 0
          ? null
          : _VocabMatch(_MatchKind.insideWord, at, form.length);
    }
    final prefix = form.substring(0, form.length - 1);
    _VocabMatch? inside;
    for (
      var at = vocab.indexOf(prefix);
      at >= 0 && at + prefix.length < vocab.length;
      at = vocab.indexOf(prefix, at + 1)
    ) {
      final length = _typedSyllableLength(vocab, at + prefix.length, last);
      if (length == null) continue;
      final total = prefix.length + length;
      if (at == 0) return _VocabMatch(_MatchKind.wordStart, 0, total);
      inside ??= _VocabMatch(_MatchKind.insideWord, at, total);
    }
    return inside;
  }

  /// How many syllables of [vocab] at [at] the typed syllable [typed] covers, or null.
  static int? _typedSyllableLength(String vocab, int at, int typed) {
    final here = vocab.codeUnitAt(at);
    if (here == typed) return 1;
    if (!isHangulSyllable(here)) return null;
    final typedFinal = hangulFinal(typed);
    final typedOpen = typed - typedFinal; // the syllable without its final
    if (typedFinal == 0) {
      return here - hangulFinal(here) == typedOpen ? 1 : null;
    }
    final initial = hangulInitialOfFinal(typedFinal);
    if (initial == null || here != typedOpen || at + 1 >= vocab.length) {
      return null;
    }
    final next = vocab.codeUnitAt(at + 1);
    return isHangulSyllable(next) && hangulInitial(next) == initial ? 2 : null;
  }
}

/// A 62-bit set of the code units in [word] (each unit's value mod 62).
int _letterSet(String word) {
  var set = 0;
  for (final unit in word.codeUnits) {
    set |= 1 << (unit % 62);
  }
  return set;
}

int _bitCount(int value) {
  var count = 0;
  for (var v = value; v != 0; v &= v - 1) {
    count++;
  }
  return count;
}
