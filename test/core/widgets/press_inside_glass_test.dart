import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/app_menu.dart';
import 'package:music_player/core/widgets/mini_player.dart';
import 'package:music_player/core/widgets/song_cover.dart';

import '../ui_test_kit.dart';

/// An ink well tints the nearest Material. On the glass's own, outside the rounded clip, the tint of
/// a pressed part is a rectangle that sticks out at the corners.
void main() {
  void expectTintInsideClip(WidgetTester tester, String text) {
    final material = find.ancestor(of: find.text(text), matching: find.byType(Material)).first;
    final glass = find.ancestor(of: material, matching: find.byType(Material)).first;
    expect(
      find.descendant(
        of: glass,
        matching: find.ancestor(of: material, matching: find.byType(ClipRRect)),
      ),
      findsOneWidget,
    );
  }

  testWidgets('the mini player shows no tint when pressed, only a focus, inside its corners', (
    tester,
  ) async {
    final progress = ValueNotifier<double>(0.4);
    addTearDown(progress.dispose);
    await tester.pumpWidget(
      themedApp(
        MiniPlayer(
          state: const MiniPlayerViewState(
            cover: CoverArt(seedKey: '1', title: 'Paper Lanterns'),
            title: 'Paper Lanterns',
            artist: 'Imaginary Duo',
            isPlaying: true,
          ),
          progress: progress,
          onOpen: () {},
          onPlayPause: () {},
          onSkipNext: () {},
          onSkipPrevious: () {},
        ),
      ),
    );
    expectTintInsideClip(tester, 'Paper Lanterns');
    final openArea = tester.widget<InkWell>(
      find.ancestor(of: find.text('Paper Lanterns'), matching: find.byType(InkWell)).first,
    );
    expect(openArea.overlayColor!.resolve({WidgetState.pressed}), Colors.transparent);
  });

  testWidgets('a pressed first choice of a menu stays inside its corners', (tester) async {
    await tester.pumpWidget(
      themedApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppMenu(context, [
              AppMenuItem(icon: AppIcons.edit, label: 'Edit tags', onSelected: () {}),
            ]),
            child: const Text('More'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expectTintInsideClip(tester, 'Edit tags');
  });
}
