import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/mixes/mix_names.dart';

void main() {
  test('cuts at the first separator and drops track numbers', () {
    expect(shortMixName('Mira Vale [Made Up] - Late Bloom').name, 'Mira Vale');
    expect(shortMixName('05 Paper Lanterns - Live').name, 'Paper Lanterns');
    expect(shortMixName('3-03. Quiet Harbour').name, 'Quiet Harbour');
    expect(shortMixName('Holst. Suite in F').name, 'Holst');
    expect(shortMixName('No. 1 Party Anthem').name, 'No. 1 Party Anthem');
    expect(shortMixName('"Glass Rivers" from the film').name, 'Glass Rivers');
  });

  test('cuts long names at a word with an ellipsis', () {
    final short = shortMixName('Tomorrow Belongs To The Lighthouse Keepers');
    expect(short.wasCut, isTrue);
    expect(short.name, 'Tomorrow Belongs To The…');
  });

  test(
    'prefers names that were not cut, keeps example order, no duplicates',
    () {
      expect(
        mixExampleNames([
          'Tomorrow Belongs To The Lighthouse Keepers',
          'Amber Road - Remix',
          'amber road',
          'Silver Kite',
        ]),
        ['Amber Road', 'Silver Kite'],
      );
    },
  );

  test('a title that gives no name is skipped, never shown empty', () {
    expect(shortMixName('「 」 Night Ferry').name, isNotEmpty);
    expect(mixExampleNames(['', '   ', 'Silver Kite']), ['Silver Kite']);
    expect(mixExampleNames(['', '  ']), isEmpty);
    expect(mixExampleNames(['\u200B', '...', 'Silver Kite']), [
      'Silver Kite',
    ], reason: 'invisible');
  });
}
