import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/app_bottom_nav.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/features/styles/styles_tab.dart';

import '../../core/ui_test_kit.dart';
import 'layout_test_kit.dart';

/// Library › Styles before the songs are analysed holds its words in every language, at normal and at
/// large text.
void main() {
  setUpAll(loadAppFonts);

  testWidgets('Styles before analysis: waiting, running and paused', (tester) async {
    final app = await pumpLayoutApp(
      tester,
      seedMore: (db, _) async => db.delete(db.songAnalysis).go(),
    );
    containerOf(tester).read(libraryTabRequestProvider.notifier).request(LibraryTab.styles);
    await tapLayout(
      tester,
      find.descendant(of: find.byType(AppBottomNav), matching: find.text('Library')),
    );
    expect(find.byType(StylesTabSliver), findsOne);
    final faults = await layoutFaultsOf(tester, 'Styles waiting');
    app.analysisJob
      ..minutesLeft = 130
      ..setCharging(true);
    await settleLayout(tester);
    faults.addAll(await layoutFaultsOf(tester, 'Styles running'));
    await tester.runAsync(app.analysisJob.pause);
    await settleLayout(tester);
    faults.addAll(await layoutFaultsOf(tester, 'Styles paused'));
    expectNoLayoutFaults(faults);
  });
}
