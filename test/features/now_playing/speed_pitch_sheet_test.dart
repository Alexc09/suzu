import 'package:flutter/material.dart';
import 'dart:ui' show Tristate;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/speed_pitch/speed_pitch_format.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/settings/speed_pitch_store.dart';
import 'package:music_player/features/now_playing/speed_pitch_badge.dart';
import 'package:music_player/features/now_playing/speed_pitch_sheet.dart';
import 'package:music_player/core/widgets/mini_player.dart';
import 'package:music_player/platform/fake_player_service.dart';

import '../../core/ui_test_kit.dart';
import 'now_playing_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  late FakePlayerService player;
  late InMemorySettingsStore settings;

  setUp(() {
    player = idlePlayer();
    settings = InMemorySettingsStore();
  });

  /// The real wiring's send: one player call per change (lib/app/wiring/player_wiring.dart).
  List<Override> overrides() => [
    sharedSettingsStoreProvider.overrideWithValue(settings),
    sendSpeedPitchProvider.overrideWithValue(
      (value) => player.setSpeedAndPitch(value.speed, value.pitchSemitones),
    ),
  ];

  Future<ProviderContainer> showSheet(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    usePhoneWindow(tester);
    final container = ProviderContainer(overrides: overrides());
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: themedApp(
          const Scaffold(body: SpeedPitchSheet()),
          brightness: brightness,
          textScale: textScale,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  group('Speed and pitch sheet', () {
    testWidgets('opens at normal with both Resets off', (tester) async {
      await showSheet(tester);
      expect(find.text('Speed and pitch'), findsOneWidget);
      expect(find.text('For this song and the ones after it, until you reset.'), findsOneWidget);
      expect(find.text('1×'), findsWidgets); // value and the 1 mark
      expect(find.text('0 st'), findsOneWidget);
      expect(
        find.text('Pitch moves the key up or down without changing the speed.'),
        findsOneWidget,
      );
      for (final reset in ['Reset speed', 'Reset pitch']) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(reset)).flagsCollection.isEnabled,
          Tristate.isFalse,
        );
      }
    });

    testWidgets('dragging speed plays it at once, one call per step, saved at the end', (
      tester,
    ) async {
      final container = await showSheet(tester);
      final speedSlider = find.byType(Slider).first;
      final width = tester.getSize(speedSlider).width;
      // The drag starts at the middle (1.25×) and moves a third of the track (0.5×) right.
      await tester.drag(speedSlider, Offset(width / 3, 0));
      await tester.pumpAndSettle();

      expect(container.read(speedPitchProvider).speed, closeTo(1.75, 0.051));
      expect(player.speed, container.read(speedPitchProvider).speed);
      expect(player.pitchSemitones, 0);
      // 1 call at start (the restore) plus at most one per 0.05 step up to 1.75×.
      expect(player.speedAndPitchCallCount, lessThanOrEqualTo(1 + 15));
      expect(settings.saved[SpeedPitchStore.speedKey], player.speed);
    });

    testWidgets('pitch and Reset', (tester) async {
      final container = await showSheet(tester);
      await container.read(speedPitchProvider.notifier).setPitch(2);
      await tester.pumpAndSettle();
      expect(find.text('+2 st'), findsOneWidget);
      expect(player.pitchSemitones, 2);
      expect(player.speed, 1);

      await tester.tap(find.bySemanticsLabel('Reset pitch'));
      await tester.pumpAndSettle();
      expect(find.text('0 st'), findsOneWidget);
      expect(player.pitchSemitones, 0);
    });

    for (final (name, brightness, scale) in [
      ('light', Brightness.light, 1.0),
      ('dark', Brightness.dark, 1.0),
      ('200% text', Brightness.light, largeTextScale),
    ]) {
      testWidgets('lays out without overflow in $name', (tester) async {
        final container = await showSheet(tester, brightness: brightness, textScale: scale);
        await container.read(speedPitchProvider.notifier).setSpeed(0.75);
        await container.read(speedPitchProvider.notifier).setPitch(-3);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('−3 st'), findsOneWidget);
      });
    }
  });

  group('Speed badges', () {
    testWidgets('Now playing’s badge shows only when changed, and opens the sheet', (tester) async {
      usePhoneWindow(tester);
      final container = ProviderContainer(overrides: overrides());
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: themedApp(
            const Scaffold(
              body: Center(child: NowPlayingSpeedBadge(placeholder: Text('no badge'))),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('no badge'), findsOneWidget);

      await container.read(speedPitchProvider.notifier).setSpeed(1.25);
      await container.read(speedPitchProvider.notifier).setPitch(2);
      await tester.pumpAndSettle();
      expect(find.text('1.25× · +2 st'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Speed and pitch changed: 1.25× · +2 st. Open speed and pitch'),
        findsOneWidget,
      );

      await tester.tap(find.text('1.25× · +2 st'));
      await tester.pumpAndSettle();
      expect(find.text('Speed and pitch'), findsOneWidget);
    });

    testWidgets(
      'a record pitch shows one decimal in the badge and the sheet; a whole one set by hand as '
      'before',
      (tester) async {
        final container = await showSheet(tester);
        final controller = container.read(speedPitchProvider.notifier);
        final format = SpeedPitchFormat(lookupAppLocalizations(const Locale('en')));
        String? badge() {
          final v = container.read(speedPitchProvider);
          return format.badge(
            speed: v.speed,
            pitchSemitones: v.pitchSemitones,
            isSpeedNormal: v.isSpeedNormal,
            isPitchNormal: v.isPitchNormal,
          );
        }

        await controller.lend(speed: 0.85, pitchFollowsSpeed: true);
        await tester.pumpAndSettle();
        expect(badge(), '0.85× · −2.8 st');
        expect(find.text('−2.8 st'), findsOneWidget, reason: 'the sheet');
        expect(tester.takeException(), isNull, reason: 'the slider between two steps');
        expect(player.pitchSemitones, closeTo(-2.81, 0.005));

        await controller.lend(speed: 1.25, pitchFollowsSpeed: true);
        expect(badge(), '1.25× · +3.9 st');
        await controller.lend(speed: 0.75, pitchFollowsSpeed: true);
        expect(badge(), '0.75× · −5.0 st', reason: '−4.98 is not whole');

        await controller.setPitch(-3);
        await tester.pumpAndSettle();
        expect(badge(), '0.75× · −3 st');
        expect(find.text('−3 st'), findsOneWidget);
      },
    );

    testWidgets('the mini player shows the small badge before the artist', (tester) async {
      usePhoneWindow(tester);
      var openCount = 0;
      await tester.pumpWidget(
        themedApp(
          Scaffold(
            body: MiniPlayer(
              state: const MiniPlayerViewState(
                songKey: '1',
                title: 'Paper Lanterns',
                artist: 'Made-up Band',
                isPlaying: true,
                progress: 0.2,
              ),
              onOpen: () {},
              onPlayPause: () {},
              onSkipNext: () {},
              onSkipPrevious: () {},
              speedBadge: '0.75×',
              onSpeedBadgeTap: () => openCount++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('0.75×'), findsOneWidget);
      expect(find.text('Made-up Band'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('0.75×')).dx,
        lessThan(tester.getTopLeft(find.text('Made-up Band')).dx),
      );
      await tester.tap(find.text('0.75×'));
      expect(openCount, 1);
    });
  });
}
