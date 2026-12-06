import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/shell/app_shell.dart';
import 'package:music_player/app/shell/main_tab.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/features/tag_editor/tag_editor_page.dart';
import 'package:music_player/features/tag_editor/tag_editor_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import 'tag_editor_test_kit.dart';

/// Review R2-F01: the tag editor opens inside a tab, under the mini player and the nav bar. The
/// last field and the AI note must scroll clear of them.

const _miniPlayerKey = ValueKey('mini player');

void main() {
  late TagEditorPhone phone;

  setUpAll(loadAppFonts);
  setUp(() => phone = TagEditorPhone());
  tearDown(() => phone.db.close());

  for (final (name, physical) in [
    ('portrait', const Size(1080, 2340)),
    ('landscape', const Size(2340, 1080)),
  ]) {
    testWidgets('$name: the AI note scrolls above the mini player and the nav bar', (tester) async {
      useS23Window(tester);
      tester.view.physicalSize = physical;
      final ids = await phone.seed([
        {
          'TITLE': ['Made-up tune'],
          'ARTIST': ['Made-up band'],
        },
      ]);
      Route<void> tabRoute(
        RouteSettings settings, {
        required MainTab tab,
        required ScrollController rootScrollController,
      }) => MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => TagEditorPage(request: TagEditorRequest(ids)),
                ),
              ),
              child: Text('Open ${tab.name}'),
            ),
          ),
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...phone.overrides,
            libraryServiceProvider.overrideWithValue(FakeLibraryService()),
          ],
          child: themedApp(
            AppShell(
              miniPlayer: const SizedBox(key: _miniPlayerKey, height: AppSizes.miniPlayerHeight),
              tabRouteBuilder: tabRoute,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open home'));
      await tester.pumpAndSettle();

      final note = find.textContaining('AI tags (style, mood');
      final list = find
          .descendant(of: find.byType(TagEditorPage), matching: find.byType(Scrollable))
          .first;
      await tester.scrollUntilVisible(note, 200, scrollable: list);
      // Scroll on to the very end: the list stops with the note above the mini player.
      await tester.drag(list, const Offset(0, -2000));
      await tester.pumpAndSettle();

      final miniPlayerTop = tester.getTopLeft(find.byKey(_miniPlayerKey)).dy;
      expect(tester.getRect(note).bottom, lessThanOrEqualTo(miniPlayerTop));
      // The last field (Lyrics) also scrolls clear of the mini player.
      final lyrics = find.ancestor(of: find.text('Lyrics'), matching: find.byType(TextField));
      expect(tester.getRect(lyrics).bottom, lessThanOrEqualTo(miniPlayerTop));
      expect(tester.takeException(), isNull);
    });
  }
}
