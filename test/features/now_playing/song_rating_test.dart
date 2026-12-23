import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/features/now_playing/song_info_sheet.dart';

import '../../core/double_tap.dart';
import '../../core/ui_test_kit.dart';
import 'chords_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('a double tap on a star sets the stars; a later tap on it clears them', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(opensChords: false);
    showSongInfoSheet(tester.element(find.byType(NowPlayingPage)), kit.ids[0]);
    await kit.settle();
    final star = find.byTooltip('3 stars');
    await tester.ensureVisible(star);
    await kit.settle(rounds: 2);
    final favourites = kit.container.read(favouritesRepositoryProvider);

    await doubleTap(tester, star);
    await kit.settle();
    expect(await tester.runAsync(() => favourites.ratingFor(kit.ids[0])), 3);

    await tester.tap(star);
    await kit.settle();
    expect(await tester.runAsync(() => favourites.ratingFor(kit.ids[0])), isNull);
    await kit.close();
  });
}
