import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/logic/fuzzy_search.dart';
import 'package:music_player/data/logic/search.dart';

/// Search speed on a big made-up library: 10,000 songs and 50,000 lyric lines.
///
/// Budgets (debug test VM on a laptop; a release phone build runs this code compiled ahead of
/// time, usually faster, and in a background isolate): each query on the songs index under
/// [_songQueryBudget], each on the lyrics index under [_lyricsQueryBudget]. Prints the timings.
/// The other tests and builds share the computer, so the fastest of [_runs] counts, and the budgets
/// leave room: they are there to catch a search that became many times slower.
const _songCount = 10000;
const _linesPerSong = 5;
const _songQueryBudget = Duration(milliseconds: 150);
const _lyricsQueryBudget = Duration(milliseconds: 300);
const _runs = 5;

const _syllables = [
  'ka',
  'mi',
  'ra',
  'no',
  'su',
  'te',
  'lo',
  'ver',
  'dan',
  'tor',
  'bel',
  'win',
  'gar',
  'sol',
  'mar',
  'pel',
  'rin',
  'zu',
  'ho',
  'qua',
  'fen',
  'dor',
  'lis',
  'tam',
];
const _kana = ['さ', 'く', 'ら', 'ゆ', 'め', 'の', 'ひ', 'か', 'り', 'そ', 'ら', 'う'];
const _hangul = ['사', '랑', '노', '래', '하', '늘', '바', '다', '별', '빛'];

String _word(Random random) {
  final r = random.nextInt(10);
  final source = r == 0 ? _kana : (r == 1 ? _hangul : _syllables);
  final length = 2 + random.nextInt(3);
  return [
    for (var i = 0; i < length; i++) source[random.nextInt(source.length)],
  ].join();
}

String _words(Random random, int min, int max) => [
  for (var i = 0; i < min + random.nextInt(max - min + 1); i++) _word(random),
].join(' ');

void main() {
  final random = Random(7);
  final songs = [
    for (var i = 0; i < _songCount; i++)
      SearchDoc(
        kind: SearchKind.song,
        key: '$i',
        fields: [
          SearchField(_words(random, 1, 4), SearchFieldRole.main),
          SearchField(_words(random, 1, 2), SearchFieldRole.other),
          SearchField(_words(random, 1, 3), SearchFieldRole.other),
          SearchField(_words(random, 1, 2), SearchFieldRole.folder),
        ],
      ),
  ];
  final lines = [
    for (var i = 0; i < _songCount * _linesPerSong; i++)
      SearchDoc(
        kind: SearchKind.lyric,
        key: '$i',
        songId: i ~/ _linesPerSong,
        startMs: i * 1000,
        fields: [SearchField(_words(random, 3, 8), SearchFieldRole.main)],
      ),
  ];
  const queries = [
    'k', 'ka', 'kami', 'kamira', 'karmi', 'vermar dan', 'hotaru', 'さく', 'ㅅㄹ', //
    '사라', 'zzzz', 'winbel torsol',
  ];

  Duration slowest(FuzzySearchIndex index, {int? limit}) {
    var worst = Duration.zero;
    for (final query in queries) {
      var hitCount = 0;
      Duration? fastest;
      for (var run = 0; run < _runs; run++) {
        final watch = Stopwatch()..start();
        hitCount = index.search(query, limit: limit).length;
        watch.stop();
        if (fastest == null || watch.elapsed < fastest) fastest = watch.elapsed;
      }
      // ignore: avoid_print
      print('  "$query": $hitCount hits in ${fastest!.inMicroseconds / 1000} ms');
      if (fastest > worst) worst = fastest;
    }
    return worst;
  }

  test('10,000 songs: every query within budget', () {
    final watch = Stopwatch()..start();
    final index = FuzzySearchIndex(songs, const SearchTuning());
    // ignore: avoid_print
    print('songs index built in ${watch.elapsedMilliseconds} ms');
    index.search('warm up');
    final worst = slowest(index);
    // ignore: avoid_print
    print('slowest song query: ${worst.inMicroseconds / 1000} ms');
    expect(worst, lessThan(_songQueryBudget));
  });

  test('50,000 lyric lines: every query within budget', () {
    final watch = Stopwatch()..start();
    final index = FuzzySearchIndex(lines, const SearchTuning());
    // ignore: avoid_print
    print('lyrics index built in ${watch.elapsedMilliseconds} ms');
    index.search('warm up');
    final worst = slowest(index, limit: const SearchTuning().maxLyricResults);
    // ignore: avoid_print
    print('slowest lyrics query: ${worst.inMicroseconds / 1000} ms');
    expect(worst, lessThan(_lyricsQueryBudget));
  });
}
