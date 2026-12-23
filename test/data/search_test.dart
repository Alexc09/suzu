import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/logic/search.dart';
import 'package:music_player/data/logic/text_fold.dart';

SearchItem label(String text, int count) =>
    SearchItem(kind: SearchKind.label, key: text, text: text, count: count);

void main() {
  final labels = SearchIndex([
    label('Soundtrack', 89),
    label('Korean', 40),
    label('K-pop', 84),
    label('Kayōkyoku', 2),
    label('Khmer', 2),
    label('Pop Rock', 32),
    label('J-pop', 121),
    label('Synth-pop', 39),
    label('Jazz', 5),
  ]);

  List<String> texts(List<SearchHit> hits) =>
      [for (final h in hits) h.item.text];

  test('word-start matches first, by count, then inside-word matches', () {
    expect(texts(labels.search('K')), [
      'K-pop', 'Korean', 'Kayōkyoku', 'Khmer', // word start, by count
      'Soundtrack', 'Pop Rock', // "k" inside a word, by count
    ]);
  });

  test('a word after a dash is a word start', () {
    expect(texts(labels.search('pop')),
        ['J-pop', 'K-pop', 'Synth-pop', 'Pop Rock']);
  });

  test('accents and case are ignored', () {
    expect(texts(labels.search('KAYO')), ['Kayōkyoku']);
    expect(foldForSearch('Ærø Café ß'), 'aero cafe ss');
  });

  test('every word must match', () {
    expect(texts(labels.search('pop ro')), ['Pop Rock']);
    expect(labels.search('   '), isEmpty);
  });

  test('spaces and signs may be left out, from the start of a word on', () {
    expect(texts(labels.search('kpop')), ['K-pop']);
    expect(texts(labels.search('SynthPop')), ['Synth-pop']);
    expect(texts(labels.search('poprock')), ['Pop Rock']);
    expect(labels.search('oprock'), isEmpty);
    expect(labels.search('kjaz'), isEmpty);
  });

  test('songs, artists, albums and playlists can be searched or filtered', () {
    final index = SearchIndex(const [
      SearchItem(kind: SearchKind.song, key: '1', text: 'Blue Night'),
      SearchItem(kind: SearchKind.artist, key: 'Bluebird', text: 'Bluebird'),
      SearchItem(kind: SearchKind.album, key: 'Into the blue', text: 'Into the blue'),
      SearchItem(kind: SearchKind.playlist, key: '4', text: 'Sky blues'),
    ]);
    expect(index.search('blue'), hasLength(4));
    expect(texts(index.search('blue', kinds: {SearchKind.artist})),
        ['Bluebird']);
  });

  test('equal matches sort by text so the order is stable', () {
    final index = SearchIndex([label('Beta', 1), label('Alpha', 1)]);
    expect(texts(index.search('a')), ['Alpha', 'Beta']);
  });
}
