import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/home/home_mix_reason.dart';
import 'package:music_player/features/mixes/mix_reason.dart';

void main() {
  group('recentStyleName', () {
    test('names the style more than half of the tagged recent songs share', () {
      final styles = {
        1: {'Pop---K-pop'},
        2: {'Pop---K-pop', 'Pop---Ballad'},
        3: {'Rock---Indie Rock'},
        4: <String>{}, // not analysed: does not count
      };
      expect(recentStyleName([1, 2, 3, 4, 5], styles), 'K-pop');
      // The Sound mixes page uses the same rule.
      expect(mixesRecentStyleName([1, 2, 3, 4, 5], styles), 'K-pop');
    });

    test('no style when none covers more than half', () {
      final styles = {
        1: {'Pop---K-pop'},
        2: {'Rock---Indie Rock'},
      };
      expect(recentStyleName([1, 2], styles), isNull);
      expect(mixesRecentStyleName([1, 2], styles), isNull);
    });

    test('no songs with styles gives no style', () {
      expect(recentStyleName([1, 2], const {}), isNull);
    });

    test('when two styles both qualify, the one on more songs wins', () {
      final styles = {
        1: {'Pop---K-pop', 'Pop---Ballad'},
        2: {'Pop---K-pop', 'Pop---Ballad'},
        3: {'Pop---K-pop'},
      };
      expect(recentStyleName([1, 2, 3], styles), 'K-pop');
    });
  });

  test('part of day: morning before noon, afternoon before 6 pm, then evening', () {
    expect(partOfDayAt(9), PartOfDay.morning);
    expect(partOfDayAt(12), PartOfDay.afternoon);
    expect(partOfDayAt(17), PartOfDay.afternoon);
    expect(partOfDayAt(18), PartOfDay.evening);
    expect(partOfDayWord(9), 'morning');
    expect(partOfDayWord(18), 'evening');
  });
}
