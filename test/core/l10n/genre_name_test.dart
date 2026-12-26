import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/l10n/genre_name.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/logic/search.dart';

import '../../data/music_map/map_test_kit.dart' show allStyles;

void main() {
  final l10n = AppLocalizationsEn();
  final genres = {for (final style in allStyles) styleGroupName(style)!};

  test('the genres with a plain name; the others keep theirs', () {
    expect(
      {
        for (final genre in genres)
          if (genreName(l10n, genre) != genre) genre: genreName(l10n, genre),
      },
      {
        'Brass & Military': 'Brass and marches',
        "Children's": 'Children’s music',
        'Folk, World, & Country': 'Folk, world and country',
        'Funk / Soul': 'Funk and soul',
        'Hip Hop': 'Hip hop',
        'Non-Music': 'Speech and sounds',
        'Stage & Screen': 'Film, games and stage',
      },
    );
  });

  test('no two genres show the same name, whatever the capitals', () {
    expect(genres, hasLength(15));
    final shown = {for (final genre in genres) genreName(l10n, genre).toLowerCase()};
    expect(shown, hasLength(genres.length));
    expect(shown, isNot(contains(l10n.mapKindOther.toLowerCase())));
  });

  test('every genre is found by its shown name and by the name of the analysis', () {
    for (final genre in genres) {
      final names = genreSearchNames(l10n, genre);
      expect(matchesOtherName(names, genre), isTrue, reason: genre);
      expect(matchesOtherName(names, genreName(l10n, genre)), isTrue, reason: genre);
    }
    final stage = genreSearchNames(l10n, 'Stage & Screen');
    for (final typed in ['film', 'GAMES', 'stage screen', 'screen ']) {
      expect(matchesOtherName(stage, typed), isTrue, reason: typed);
    }
    expect(matchesOtherName(genreSearchNames(l10n, "Children's"), "children's music"), isTrue);
    for (final typed in ['', 'fi', 'creen', 'film jazz']) {
      expect(matchesOtherName(stage, typed), isFalse, reason: typed);
    }
    expect(matchesOtherName(genreSearchNames(l10n, null), 'film'), isFalse);
  });

  test('a match in the name itself comes before one in the genre, also with fewer songs', () {
    final index = SearchIndex([
      SearchItem(
        kind: SearchKind.label,
        key: 'score',
        text: 'Score',
        otherNames: genreSearchNames(l10n, 'Stage & Screen'),
        count: 90,
      ),
      const SearchItem(kind: SearchKind.label, key: 'film', text: 'Film pop', count: 1),
    ]);
    expect([for (final hit in index.search('film')) hit.item.key], ['film', 'score']);
  });
}
