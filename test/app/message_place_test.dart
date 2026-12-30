import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/glass/glass_scope.dart';
import 'package:music_player/core/widgets/mini_player.dart';
import 'package:music_player/core/widgets/sheet_message.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/data/sound/own_sounds.dart';
import 'package:music_player/features/now_playing/chords/chord_progression_sheet.dart';
import 'package:music_player/features/now_playing/now_playing_body.dart';
import 'package:music_player/features/now_playing/now_playing_controls.dart';
import 'package:music_player/features/now_playing/now_playing_cover.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/features/now_playing/now_playing_view_model.dart';
import 'package:music_player/features/now_playing/song_info_sheet.dart';
import 'package:music_player/features/now_playing/speed_pitch_sheet.dart';
import 'package:music_player/features/player_bar/song_queue_items.dart';
import 'package:music_player/features/sound/effects/effects_sheet.dart';
import 'package:music_player/features/styles/label_picker_sheet.dart';

import '../core/ui_test_kit.dart';
import '../features/library_scan/scan_test_kit.dart' show musicRoot;
import 'app_test_kit.dart';

/// In the whole app: messages show at the bottom of the screen, over a page, over a sheet and after it.
/// The player's own show over the lower edge of the cover, the lyrics or the chords.
void main() {
  setUpAll(loadAppFonts);

  const screen = Size(360, 780);
  const systemBar = 24.0;
  const keyboard = 300.0;

  /// With a song that plays.
  Future<(TestApp, BuildContext, ProviderContainer)> start(WidgetTester tester) async {
    final app = TestApp(isOnboardingFinished: true);
    await tester.runAsync(
      () => LibraryRepository(
        app.db,
        DateTime.now,
      ).setPickedFolders([const PickedFolder(path: musicRoot, relativePath: 'Music/')]),
    );
    await app.start(tester, size: screen);
    final ratio = tester.view.devicePixelRatio;
    final bars = FakeViewPadding(top: 40 * ratio, bottom: systemBar * ratio);
    tester.view
      ..padding = bars
      ..viewPadding = bars;
    await app.settle(tester);
    final container = ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
    container.read(effectsProvider);
    final songs = await tester.runAsync(() => app.db.select(app.db.songs).get());
    await app.player.setQueue([for (final song in songs!) queueItemForSong(song)]);
    await app.settle(tester);
    return (app, container.read(rootNavigatorKeyProvider).currentContext!, container);
  }

  /// A message goes after a few seconds, so this does not wait until all is still.
  Future<void> wait(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  Rect messageRect(WidgetTester tester, String message) => tester.getRect(
    find.ancestor(of: find.text(message).hitTestable(), matching: find.byType(GlassPane)).first,
  );

  void expectJustAbove(double floor, Rect message, {String? reason}) =>
      expect(message.bottom, inInclusiveRange(floor - _gap, floor), reason: reason);

  Future<void> openPlayer(WidgetTester tester, BuildContext page) async {
    Navigator.of(page).push(NowPlayingPage.route()).ignore();
    await wait(tester);
    expect(find.byType(NowPlayingBigCover), findsOneWidget);
  }

  for (final (name, size) in [('upright', screen), ('on its side', screen.flipped)]) {
    testWidgets('changes to an own sound are saved over the player, then the sheet closes: at the '
        'bottom both times ($name)', (tester) async {
      final (_, page, container) = await start(tester);
      await openPlayer(tester, page);
      tester.view.physicalSize = size * tester.view.devicePixelRatio;
      await wait(tester);
      final effects = container.read(effectsProvider.notifier)..setAmount(SoundEffect.reverb, 30);
      container.read(ownSoundActionsProvider).saveNew('Gym');
      effects.setAmount(SoundEffect.reverb, 60);
      showEffectsSheet(tester.element(find.byType(NowPlayingPage))).ignore();
      await wait(tester);
      await tester.tap(find.text('Save sound'));
      await wait(tester);
      await tester.ensureVisible(find.text('Save'));
      await tester.pump();
      await tester.tap(find.text('Save'));
      await wait(tester);
      const saved = 'Saved your changes to “Gym”';
      final floor = size.height - systemBar;
      expectJustAbove(floor, messageRect(tester, saved), reason: 'over the sheet');

      Navigator.of(tester.element(find.byType(EffectsSheet))).pop();
      await wait(tester);
      expect(find.byType(EffectsSheet), findsNothing);
      expectJustAbove(floor, messageRect(tester, saved), reason: 'on the player');
      await tester.pump(const Duration(seconds: 8));
    });
  }

  testWidgets('on the player: over the cover, the lyrics or the chords, and over no button', (
    tester,
  ) async {
    final (_, page, _) = await start(tester);
    await openPlayer(tester, page);
    for (final view in ['Cover', 'Lyrics', 'Chords']) {
      if (view != 'Cover') await tester.tap(find.text(view));
      await wait(tester);
      showAppSnackBar(tester.element(find.byType(NowPlayingBody)), message: 'Over $view');
      await wait(tester);
      final message = messageRect(tester, 'Over $view');
      final controls = tester.getRect(find.byType(NowPlayingControls));
      expect(message.bottom, lessThan(controls.top), reason: view);
      if (view == 'Cover') {
        final cover = tester.getRect(find.byType(NowPlayingBigCover));
        expect(message.bottom, moreOrLessEquals(cover.bottom - 12, epsilon: 0.5));
      }
      await tester.pump(const Duration(seconds: 8));
      await wait(tester);
    }
  });

  testWidgets('on a page: above the small player', (tester) async {
    final (_, page, _) = await start(tester);
    showAppSnackBar(page, message: 'On Home');
    await wait(tester);
    expectJustAbove(tester.getRect(find.byType(MiniPlayer)).top, messageRect(tester, 'On Home'));
    await tester.pump(const Duration(seconds: 8));
  });

  final sheets = <String, (Type, Future<void> Function(BuildContext, int))>{
    'EQ & FX': (EffectsSheet, (context, _) => showEffectsSheet(context)),
    'Speed and pitch': (SpeedPitchSheet, (context, _) => showSpeedPitchSheet(context)),
    'Song info': (SongInfoSheet, showSongInfoSheet),
    'the chord progression': (ChordProgressionSheet, showChordProgressionSheet),
    'the label picker': (LabelPickerSheet, (context, _) => showLabelPickerSheet(context)),
  };
  for (final MapEntry(key: name, value: (type, show)) in sheets.entries) {
    testWidgets('over $name: at the bottom, above the keyboard while that is open, and on the '
        'player after it', (tester) async {
      final (_, page, container) = await start(tester);
      await openPlayer(tester, page);
      final songId = container.read(nowPlayingSongIdProvider)!;
      show(tester.element(find.byType(NowPlayingPage)), songId).ignore();
      await wait(tester);
      final inSheet = tester.element(
        find.descendant(of: find.byType(type), matching: find.byType(Text)).first,
      );
      showSnackBarOverSheet(inSheet, message: 'Changed', onUndo: () {});
      await wait(tester);
      final floor = screen.height - systemBar;
      expectJustAbove(floor, messageRect(tester, 'Changed'), reason: 'over the sheet');
      final sheet = find.ancestor(
        of: find.byElementPredicate((e) => e == inSheet),
        matching: find.byType(GlassPane),
      );
      final sheetGlass = tester.getRect(sheet.last);
      final message = messageRect(tester, 'Changed');
      expect(message.left - sheetGlass.left, 8, reason: 'no thin strip of the sheet round it');
      expect(sheetGlass.bottom - message.bottom, greaterThanOrEqualTo(8), reason: 'nor under it');
      // Glass sees nothing of its own scope: in the sheet's, the message would show what is under the sheet.
      final messageScope = tester
          .element(find.text('Changed').hitTestable())
          .findAncestorRenderObjectOfType<RenderGlassScope>()!;
      final sheetScope = inSheet.findAncestorRenderObjectOfType<RenderGlassScope>()!;
      expect(messageScope, isNot(sheetScope));
      expect(sheetScope.getTransformTo(messageScope), Matrix4.identity());

      tester.view.viewInsets = FakeViewPadding(bottom: keyboard * tester.view.devicePixelRatio);
      await tester.pump(const Duration(milliseconds: 300));
      expectJustAbove(
        screen.height - keyboard,
        messageRect(tester, 'Changed'),
        reason: 'above the keyboard',
      );
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pump(const Duration(milliseconds: 300));
      expectJustAbove(floor, messageRect(tester, 'Changed'), reason: 'keyboard closed');

      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await wait(tester);
      expect(find.byType(type), findsNothing);
      expectJustAbove(floor, messageRect(tester, 'Changed'), reason: 'on the player');
      await tester.pump(const Duration(seconds: 8));
    });
  }
}

/// The most room between a message and what is under it.
const double _gap = 8;
