import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/selection/selectable_song_list.dart';
import 'package:music_player/core/selection/song_selection.dart';
import 'package:music_player/core/widgets/app_top_bar.dart';
import 'package:music_player/core/widgets/glass_top_buttons.dart';
import 'package:music_player/core/widgets/keeps_its_room.dart';
import 'package:music_player/core/widgets/page_bar.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/core/widgets/song_row.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';

import '../ui_test_kit.dart';

void main() {
  testWidgets('hidden, it has its room but takes no tap, no focus and is not read out', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    final focus = FocusNode();
    addTearDown(focus.dispose);
    Future<void> show({required bool isVisible}) => tester.pumpWidget(
      themedApp(
        Center(
          child: KeepsItsRoom(
            isVisible: isVisible,
            child: TextButton(
              focusNode: focus,
              onPressed: () => taps++,
              child: const Text('Made-up button'),
            ),
          ),
        ),
      ),
    );
    await show(isVisible: true);
    final room = tester.getRect(find.byType(TextButton));
    await tester.tapAt(room.center);
    expect(taps, 1);
    expect(find.semantics.byLabel('Made-up button'), findsOneWidget);

    await show(isVisible: false);
    expect(tester.getRect(find.byType(TextButton)), room);
    await tester.tapAt(room.center);
    focus.requestFocus();
    await tester.pump();
    expect(taps, 1);
    expect(focus.hasFocus, isFalse);
    expect(find.semantics.byLabel('Made-up button'), findsNothing);
    handle.dispose();
  });

  testWidgets('while songs are picked, a tap where the ⋮ was ticks the song', (tester) async {
    usePhoneWindow(tester);
    var moreTaps = 0;
    await tester.pumpWidget(
      ProviderScope(
        child: themedApp(
          Scaffold(
            body: SelectableSongList(
              listKey: 'songs',
              songIds: const [1, 2],
              child: Column(
                children: [
                  for (final id in const [1, 2])
                    SongRow(
                      songId: id,
                      title: 'Made-up Song $id',
                      artist: 'Made-up Artist',
                      duration: const Duration(minutes: 3),
                      cover: CoverArt(seedKey: '$id', title: 'Made-up Song $id'),
                      onTap: () {},
                      onMore: () => moreTaps++,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final more = tester.getCenter(find.byType(IconButton).last);
    await tester.longPress(find.text('Made-up Song 1'));
    await tester.pumpAndSettle();
    await tester.tapAt(more);
    await tester.pumpAndSettle();
    expect(moreTaps, 0);
    final container = ProviderScope.containerOf(tester.element(find.byType(SongRow).first));
    expect(container.read(songSelectionProvider).isSelected(2), isTrue);
  });

  testWidgets('the top bars under the selection bar take no taps', (tester) async {
    usePhoneWindow(tester);
    Future<void> show(Widget page, {required bool isCovered}) => tester.pumpWidget(
      ProviderScope(
        child: themedApp(AppTopBarHost(isCovered: isCovered, child: page)),
      ),
    );
    final button = find.byType(GlassTopButtons);
    for (final page in <Widget>[
      const PageScaffold(title: 'Made-up page', body: SizedBox.expand()),
      const Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: AppTopBar(buttons: TopBarButtons.list),
        ),
      ),
    ]) {
      await show(page, isCovered: false);
      expect(button.hitTestable(), findsWidgets, reason: '$page');
      await show(page, isCovered: true);
      expect(button, findsWidgets);
      expect(button.hitTestable(), findsNothing, reason: '$page');
    }
  });

  testWidgets('Undo does nothing once its message has faded out', (tester) async {
    usePhoneWindow(tester);
    var undoCount = 0;
    await tester.pumpWidget(
      themedApp(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showAppSnackBar(context, message: 'Removed', onUndo: () => undoCount++),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    final undo = tester.getCenter(find.text('Undo'));
    ScaffoldMessenger.of(tester.element(find.text('Show'))).hideCurrentSnackBar();
    await tester.pump();
    // The message takes 160 ms to go; Flutter takes it away a little later.
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Undo'), findsOneWidget);
    await tester.tapAt(undo);
    expect(undoCount, 0);
  });
}
