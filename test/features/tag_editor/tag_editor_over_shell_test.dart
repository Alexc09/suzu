import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/shell/app_shell.dart';
import 'package:music_player/app/shell/main_tab.dart';
import 'package:music_player/app/wiring/feature_actions.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/widgets/app_bottom_nav.dart';
import 'package:music_player/features/library/library_seams.dart';
import 'package:music_player/features/tag_editor/tag_editor_page.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_song_rescue_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import 'tag_editor_test_kit.dart';

/// Edit tags opens over the whole screen (design `.opage`), without the mini player and the nav bar.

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
    testWidgets('$name: Edit tags covers the mini player and the nav bar', (tester) async {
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
              onPressed: () => ProviderScope.containerOf(
                context,
              ).read(librarySongActionsProvider).editTags(context, ids),
              child: Text('Open ${tab.name}'),
            ),
          ),
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...featureActionOverrides(),
            ...phone.overrides,
            songRescueServiceProvider.overrideWithValue(FakeSongRescueService()),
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
      await tester.drag(list, const Offset(0, -2000));
      await tester.pumpAndSettle();

      expect(note.hitTestable(), findsOneWidget);
      // Both lie under the page, which is opaque, so they are not drawn.
      expect(find.byKey(_miniPlayerKey), findsNothing);
      expect(find.byType(AppBottomNav), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
