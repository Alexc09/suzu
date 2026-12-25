import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/delete/undo_countdown_look.dart';
import 'package:music_player/core/theme/app_icons.dart';

import 'playlist_order_kit.dart';
import 'playlist_test_kit.dart';

void main() {
  testWidgets('"Remove from playlist" shows the time for Undo running out', (tester) async {
    final page = await OrderPage.open(tester);
    await tester.tap(
      find.descendant(of: page.row(1), matching: find.byIcon(AppIcons.moreVert)).first,
    );
    await settle(tester);
    await tester.tap(find.text('Remove from playlist'));
    await settle(tester);
    double filled() => tester
        .widget<UndoCountdownLook>(
          find.ancestor(of: find.text('Undo'), matching: find.byType(UndoCountdownLook)),
        )
        .elapsed
        .value;
    final before = filled();
    await tester.pump(const Duration(seconds: 1));
    expect(filled(), closeTo(before + 0.2, 0.01));
    await page.close();
  });

  testWidgets('Undo of "Remove from playlist" works after the page has closed', (tester) async {
    final page = await OrderPage.open(tester);
    await tester.tap(
      find.descendant(of: page.row(1), matching: find.byIcon(AppIcons.moreVert)).first,
    );
    await settle(tester);
    await tester.tap(find.text('Remove from playlist'));
    await settle(tester);
    expect(await page.saved(), [0, 2, 3, 4]);
    await page.leave();

    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(await page.saved(), [0, 1, 2, 3, 4]);
    await page.close();
  });
}
