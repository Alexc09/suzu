import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/playlists/playlist_name_sheet.dart';

import '../../core/ui_test_kit.dart';

/// Review R3-A01: in landscape the keyboard covered the New playlist sheet's name field, its
/// "already have a playlist" message and Cancel / Create, and the sheet did not scroll.
void main() {
  const pixelRatio = 2.625;
  // Galaxy S23 in landscape: the camera cutout at the left, the status and gesture bars.
  const systemBars = FakeViewPadding(left: 137, top: 90, bottom: 63);
  // About the height of Gboard in landscape on the S23, in dp.
  const keyboardHeight = 230.0;

  setUpAll(loadAppFonts);

  for (final (name, keyboard) in [('keyboard up', keyboardHeight), ('no keyboard', 0.0)]) {
    testWidgets('landscape, $name: the field, its message and both buttons show', (tester) async {
      tester.view.physicalSize = const Size(2340, 1080);
      tester.view.devicePixelRatio = pixelRatio;
      tester.view.padding = systemBars;
      tester.view.viewPadding = systemBars;
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard * pixelRatio);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            playlistNamesProvider.overrideWith((ref) => Stream.value(const [(id: 1, name: 'Gym')])),
          ],
          child: themedApp(
            Builder(
              builder: (context) => TextButton(
                onPressed: () => showPlaylistNameSheet(
                  context,
                  title: 'New playlist',
                  subtitle: 'Made-up song goes in first.',
                  initialName: 'New playlist',
                  confirmLabel: 'Create',
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'gym');
      await tester.pumpAndSettle();

      final screen = tester.view.physicalSize / pixelRatio;
      final visible = Rect.fromLTRB(
        0,
        systemBars.top / pixelRatio,
        screen.width,
        screen.height,
      ).intersect(Rect.fromLTRB(0, 0, screen.width, screen.height - keyboard));
      for (final finder in [
        find.byType(EditableText),
        find.text('You already have a playlist called “Gym”.'),
        find.text('Cancel'),
        find.text('Create'),
      ]) {
        final rect = tester.getRect(finder);
        expect(
          visible.contains(rect.topLeft) && visible.contains(rect.bottomRight - const Offset(1, 1)),
          isTrue,
          reason: '$finder at $rect is outside $visible',
        );
      }
      expect(find.text('Cancel').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
