import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/features/library/library_groups.dart';
import 'package:music_player/features/library/song_list_page.dart';

import '../../core/ui_test_kit.dart';
import 'layout_test_kit.dart';

/// A folder's page with a real title holds its words in every language, at normal and at large text.
void main() {
  setUpAll(loadAppFonts);

  testWidgets('the page of a folder with a long name', (tester) async {
    await pumpLayoutApp(tester);
    const name = 'Made-up/Unvergessliche Weihnachtsgeschichten/CD 2';
    await openLayout(
      tester,
      (context) => pushSongList(
        context,
        kind: SongListKind.folder,
        title: name,
        group: const SongGroup(name: name, songIds: [1, 2, 3]),
      ),
    );
    await expectLayoutHolds(tester, 'A long folder');
  });

  testWidgets('the page of the main music folder', (tester) async {
    await pumpLayoutApp(tester);
    // The title is made when the page opens.
    expectNoLayoutFaults(
      await menuFaultsOf(tester, 'Main music folder', () async {
        final context = layoutContext(tester);
        pushSongList(
          context,
          kind: SongListKind.folder,
          title: AppLocalizations.of(context).libraryMusicRoot,
          group: SongGroup(name: '', songIds: [for (var id = 1; id <= 14; id++) id]),
        );
      }),
    );
  });
}
