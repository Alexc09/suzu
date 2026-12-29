import 'package:flutter/material.dart';
import 'dart:ui' show Tristate;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/speed_pitch/speed_pitch_format.dart';
import 'package:music_player/core/speed_pitch/value_slider.dart';
import 'package:music_player/core/glass/glass_switch.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/settings/speed_pitch_store.dart';
import 'package:music_player/features/now_playing/speed_pitch_badge.dart';
import 'package:music_player/features/now_playing/speed_pitch_sheet.dart';
import 'package:music_player/core/speed_pitch/speed_badge.dart';
import 'package:music_player/core/widgets/mini_player.dart';
import 'package:music_player/core/widgets/song_cover.dart';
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
      (value) => player.setSpeedAndPitch(value.speed, value.pitchHeard),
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

    testWidgets('− and + move the pitch by exactly 0.1, up to the ends', (tester) async {
      final container = await showSheet(tester);
      Future<void> tap(String label) async {
        await tester.tap(find.byTooltip(label));
        await tester.pumpAndSettle();
      }

      IconButton button(String label) => tester.widget<IconButton>(
        find.ancestor(of: find.byTooltip(label), matching: find.byType(IconButton)),
      );

      for (final pitch in [0.1, 0.2, 0.3]) {
        await tap('Pitch up');
        expect(player.pitchSemitones, pitch);
      }
      expect(find.text('+0.3 st'), findsOneWidget);
      expect(settings.saved[SpeedPitchStore.pitchSemitonesKey], 0.3);
      await container.read(speedPitchProvider.notifier).setPitch(5.9);
      await tester.pumpAndSettle();
      await tap('Pitch up');
      expect((player.pitchSemitones, button('Pitch up').onPressed), (6, null));

      final controller = container.read(speedPitchProvider.notifier);
      await controller.setSpeed(0.85);
      await controller.setPitchFollowsSpeed(isOn: true);
      await tester.pumpAndSettle();
      expect((button('Pitch up').onPressed, button('Pitch down').onPressed), (null, null));
      await controller.setPitchFollowsSpeed(isOn: false);
      await tester.pumpAndSettle();
      await tap('Pitch down');
      expect(player.pitchSemitones, -2.9, reason: '−2.81 was shown as −2.8');
    });

    testWidgets('a finger reaches 0.1 on the slider, and the screen reader moves by it', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await showSheet(tester);
      final slider = tester.getRect(find.byType(Slider).last);
      // The drop's centre stops 14 from each end.
      final step = (slider.width - 28) / 120;
      final finger = await tester.startGesture(slider.center);
      final reached = <double>[];
      for (var i = 1; i <= 25; i++) {
        await finger.moveTo(slider.center + Offset(step * i, 0));
        await tester.pump();
        reached.add(player.pitchSemitones);
      }
      expect(reached.toSet(), containsAll([for (var i = 10; i <= 25; i++) i / 10]));
      await finger.up();
      await tester.pumpAndSettle();
      expect(player.pitchSemitones, 2.5);

      final node = find.semantics.byLabel('Pitch');
      expect(
        node.evaluate().single,
        isSemantics(value: '+2.5 st', increasedValue: '+2.6 st', decreasedValue: '+2.4 st'),
      );
      tester.semantics.increase(node);
      await tester.pumpAndSettle();
      expect(player.pitchSemitones, 2.6);
      semantics.dispose();
    });

    test('a pitch is written with the language\'s decimal sign', () {
      for (final (language, text) in [('en', '+0.3 st'), ('de', '+0,3')]) {
        final format = SpeedPitchFormat(lookupAppLocalizations(Locale(language)));
        expect(format.pitch(0.3), startsWith(text));
      }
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
        await container.read(speedPitchProvider.notifier).setPitchFollowsSpeed(isOn: true);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('−5 st'), findsOneWidget);
        expect(
          find.text('Like a record: slower sounds lower, faster sounds higher.'),
          findsOneWidget,
        );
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
      'Pitch follows speed shows the pitch heard rounded to 0.1, without ".0", in the badge, the '
      'chip and the sheet; the player gets the exact one',
      (tester) async {
        final container = await showSheet(tester);
        final controller = container.read(speedPitchProvider.notifier);
        final format = SpeedPitchFormat(lookupAppLocalizations(const Locale('en')));
        String? badge() {
          final v = container.read(speedPitchProvider);
          return format.badge(
            speed: v.speed,
            pitchSemitones: v.pitchHeard,
            isSpeedNormal: v.isSpeedNormal,
            isPitchNormal: v.isPitchNormal,
          );
        }

        String? chip() {
          final v = container.read(speedPitchProvider);
          return format.chip(
            speed: v.speed,
            pitchSemitones: v.pitchHeard,
            isSpeedNormal: v.isSpeedNormal,
            isPitchNormal: v.isPitchNormal,
          );
        }

        await controller.lend(const SoundSpeedPitch(speed: 0.85, pitchFollowsSpeed: true));
        await tester.pumpAndSettle();
        expect(badge(), '0.85× · −2.8 st');
        expect(chip(), '0.85× · −2.8');
        expect(find.text('−2.8 st'), findsOneWidget, reason: 'the sheet');
        expect(tester.takeException(), isNull, reason: 'the slider between two steps');
        expect(player.pitchSemitones, SpeedPitch.recordPitchOf(0.85), reason: 'exact');

        await controller.lend(const SoundSpeedPitch(speed: 1.25, pitchFollowsSpeed: true));
        expect(badge(), '1.25× · +3.9 st');
        await controller.lend(const SoundSpeedPitch(speed: 0.75, pitchFollowsSpeed: true));
        expect(badge(), '0.75× · −5 st', reason: '−4.98 rounds to a whole number');
        await controller.lend(const SoundSpeedPitch(speed: 1, pitchFollowsSpeed: true));
        expect(badge(), isNull, reason: 'at 1× nothing shows');

        await controller.giveBack();
        await controller.setPitch(-3);
        await tester.pumpAndSettle();
        expect(badge(), '−3 st');
        expect(find.text('−3 st'), findsOneWidget);
      },
    );

    testWidgets(
      'the switch: the whole row flips it, the pitch slider then shows the pitch heard and cannot '
      'move, Reset off, the number grey; off keeps that pitch, and it moves by itself',
      (tester) async {
        final container = await showSheet(tester);
        final controller = container.read(speedPitchProvider.notifier);
        await controller.setPitch(2);
        await controller.setSpeed(0.85);
        await tester.pumpAndSettle();
        expect(
          find.text('Like a record: slower sounds lower, faster sounds higher.'),
          findsOneWidget,
        );
        // Between the Speed and the Pitch slider.
        final rowTop = tester.getTopLeft(find.text('Pitch follows speed')).dy;
        expect(tester.getTopLeft(find.text('Speed')).dy, lessThan(rowTop));
        expect(tester.getTopLeft(find.text('Pitch')).dy, greaterThan(rowTop));

        await tester.tap(find.text('Like a record: slower sounds lower, faster sounds higher.'));
        await tester.pumpAndSettle();
        expect(container.read(speedPitchProvider).pitchFollowsSpeed, isTrue);
        expect(player.pitchSemitones, SpeedPitch.recordPitchOf(0.85));
        expect(find.text('−2.8 st'), findsOneWidget);
        final number = tester.widget<Text>(find.text('−2.8 st'));
        final colors = Theme.of(tester.element(find.text('−2.8 st'))).colorScheme;
        expect(number.style?.color, colors.onSurfaceVariant, reason: 'muted, not primary');
        final pitchSlider = tester.widget<ValueSlider>(find.byType(ValueSlider).last);
        expect(pitchSlider.onChanged, isNull, reason: 'cannot be moved, read as disabled');
        expect(pitchSlider.valueText(pitchSlider.value), '−2.8 st', reason: 'TalkBack');
        expect(
          tester.getSemantics(find.bySemanticsLabel('Reset pitch')).flagsCollection.isEnabled,
          Tristate.isFalse,
        );
        expect(
          tester.getSemantics(find.byType(GlassSwitch)),
          isSemantics(
            label: 'Pitch follows speed\nLike a record: slower sounds lower, faster sounds higher.',
            hasToggledState: true,
            isToggled: true,
          ),
          reason: 'TalkBack reads the row as one switch',
        );

        await controller.setSpeed(0.5);
        await tester.pumpAndSettle();
        expect(find.text('−12 st'), findsOneWidget, reason: 'the real value beyond the end');
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Pitch follows speed'));
        await tester.pumpAndSettle();
        expect(find.text('−12 st'), findsOneWidget, reason: 'the pitch heard stays');
        expect(player.pitchSemitones, -12);
        final freed = tester.widget<ValueSlider>(find.byType(ValueSlider).last);
        expect(freed.onChanged, isNotNull);
        expect(freed.valueText(freed.value), '−12 st', reason: 'TalkBack');
        await tester.tap(find.bySemanticsLabel('Reset pitch'));
        await tester.pumpAndSettle();
        expect((player.speed, player.pitchSemitones), (0.5, 0));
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
                cover: CoverArt(seedKey: '1', title: 'Paper Lanterns'),
                title: 'Paper Lanterns',
                artist: 'Made-up Band',
                isPlaying: true,
              ),
              progress: const AlwaysStoppedAnimation(0.2),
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

    for (final (width, scale) in [(412.0, 1.0), (412.0, 2.0), (320.0, 2.0)]) {
      testWidgets('the small badge shows its whole text, $width wide at $scale× text', (
        tester,
      ) async {
        usePhoneWindow(tester, size: Size(width, 640));
        const text = '0.75× · −12 st';
        Widget miniPlayer({String? speedBadge}) => themedApp(
          Align(
            child: MiniPlayer(
              state: const MiniPlayerViewState(
                cover: CoverArt(seedKey: '1', title: 'Paper Lanterns'),
                title: 'Paper Lanterns',
                artist: 'Made-up Band',
                isPlaying: true,
              ),
              progress: const AlwaysStoppedAnimation(0.2),
              onOpen: () {},
              onPlayPause: () {},
              onSkipNext: () {},
              onSkipPrevious: () {},
              speedBadge: speedBadge,
              onSpeedBadgeTap: () {},
            ),
          ),
          textScale: scale,
        );
        await tester.pumpWidget(miniPlayer());
        final heightWithout = tester.getSize(find.byType(MiniPlayer)).height;
        await tester.pumpWidget(miniPlayer(speedBadge: text));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expectTextWhole(tester, find.text(text));
        final pill = tester.getRect(
          find.descendant(of: find.byType(SpeedBadge), matching: find.byType(Container)),
        );
        final words = tester.getRect(find.text(text));
        expect(pill.top <= words.top && words.bottom <= pill.bottom, isTrue);
        expect(pill.height, scale == 1 ? 18 : greaterThan(words.height));
        expect(pill.right, lessThan(tester.getRect(find.byTooltip('Pause')).left));
        expect(tester.getSize(find.byType(MiniPlayer)).height, heightWithout);
      });
    }
  });
}
