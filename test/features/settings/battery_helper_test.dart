import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_colors.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/settings/battery_helper_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/battery_helper/battery_helper_page.dart';
import 'package:music_player/features/settings/battery_helper/battery_helper_view_model.dart';
import 'package:music_player/features/settings/battery_helper/battery_status_card.dart';
import 'package:music_player/features/settings/battery_helper/phone_maker.dart';
import 'package:music_player/platform/fake_battery_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';

void main() {
  group('phoneMakerOf', () {
    const tuning = BatteryHelperTuning();

    test('maps what phones report to the brand steps, ignoring case', () {
      expect(phoneMakerOf('samsung', tuning), PhoneMaker.samsung);
      expect(phoneMakerOf('Xiaomi', tuning), PhoneMaker.xiaomi);
      expect(phoneMakerOf('Redmi', tuning), PhoneMaker.xiaomi);
      expect(phoneMakerOf('POCO', tuning), PhoneMaker.xiaomi);
      expect(phoneMakerOf('Google', tuning), PhoneMaker.pixel);
      expect(phoneMakerOf('OnePlus', tuning), PhoneMaker.other);
      expect(phoneMakerOf('', tuning), PhoneMaker.other);
    });

    test('reads the brand names from tuning', () {
      const custom = BatteryHelperTuning(xiaomiMakers: ['blackshark']);
      expect(phoneMakerOf('BlackShark', custom), PhoneMaker.xiaomi);
      expect(phoneMakerOf('Redmi', custom), PhoneMaker.other);
    });
  });

  late FakeBatteryService battery;
  late InMemorySettingsStore settings;

  setUp(() {
    battery = FakeBatteryService(manufacturer: 'Xiaomi');
    settings = InMemorySettingsStore();
  });

  List<Override> overrides() => [
    batteryServiceProvider.overrideWithValue(battery),
    sharedSettingsStoreProvider.overrideWithValue(settings),
  ];

  group('BatteryHelperViewModel', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer(overrides: overrides());
      container.listen(batteryHelperProvider, (_, _) {});
    });
    tearDown(() => container.dispose());

    BatteryHelperState state() => container.read(batteryHelperProvider);

    test('opens on the phone’s own brand and battery state', () async {
      await pumpEventQueue();
      expect(state().batteryUse, BatteryUse.optimised);
      expect(state().detectedMaker, PhoneMaker.xiaomi);
      expect(state().shownMaker, PhoneMaker.xiaomi);
    });

    test('a picked brand is saved and wins over the detected one', () async {
      await pumpEventQueue();
      await container.read(batteryHelperProvider.notifier).pickMaker(PhoneMaker.pixel);
      expect(state().shownMaker, PhoneMaker.pixel);
      expect(settings.saved[BatteryHelperStore.pickedMakerKey], 'pixel');

      final restarted = ProviderContainer(overrides: overrides());
      addTearDown(restarted.dispose);
      restarted.listen(batteryHelperProvider, (_, _) {});
      await pumpEventQueue();
      expect(restarted.read(batteryHelperProvider).shownMaker, PhoneMaker.pixel);
      expect(restarted.read(batteryHelperProvider).detectedMaker, PhoneMaker.xiaomi);
    });

    test('refresh reads the new state after the user changed it', () async {
      await pumpEventQueue();
      battery.batteryUse = BatteryUse.unrestricted;
      await container.read(batteryHelperProvider.notifier).refresh();
      expect(state().batteryUse, BatteryUse.unrestricted);
    });

    test('says when no settings screen could be opened', () async {
      final viewModel = container.read(batteryHelperProvider.notifier);
      expect(await viewModel.openBatterySettings(), isTrue);
      battery.canOpenSettings = false;
      expect(await viewModel.openBatterySettings(), isFalse);
      expect(battery.openCount, 1);
    });
  });

  group('BatteryHelperPage', () {
    setUpAll(loadAppFonts);

    Future<void> showPage(
      WidgetTester tester, {
      Brightness brightness = Brightness.light,
      double textScale = 1,
    }) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides(),
          child: themedApp(const BatteryHelperPage(), brightness: brightness, textScale: textScale),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('the last line scrolls clear of the gesture bar', (tester) async {
      const gestureBar = 24.0;
      tester.view.padding = const FakeViewPadding(bottom: gestureBar * 2);
      await showPage(tester);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
      await tester.pumpAndSettle();
      final lastLine = find.textContaining('Steps follow dontkillmyapp.com');
      expect(
        tester.getRect(lastLine).bottom,
        lessThan(tester.getRect(find.byType(BatteryHelperPage)).bottom - gestureBar),
      );
    });

    testWidgets('shows each battery state in plain words', (tester) async {
      final expected = {
        BatteryUse.optimised: 'Battery use: Optimised',
        BatteryUse.unrestricted: 'Battery use: Unrestricted',
        BatteryUse.restricted: 'Battery use: Restricted',
        BatteryUse.unknown: 'The app couldn’t check battery use on this phone',
      };
      for (final MapEntry(key: use, value: title) in expected.entries) {
        battery.batteryUse = use;
        await showPage(tester);
        expect(find.text(title), findsOneWidget, reason: '$use');
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('shows the detected brand’s steps and switches brands', (tester) async {
      await showPage(tester);
      expect(find.text('Turn on “Autostart”.'), findsOneWidget);

      await tester.tap(find.text('Samsung'));
      await tester.pumpAndSettle();
      expect(find.text('Choose “Unrestricted”.'), findsOneWidget);
      expect(find.text('Turn on “Autostart”.'), findsNothing);
      expect(find.textContaining('Suzu'), findsWidgets);
    });

    testWidgets('the button opens the settings, and the card follows on return', (tester) async {
      await showPage(tester);
      await tester.tap(find.text('Open battery settings'));
      await tester.pumpAndSettle();
      expect(battery.openCount, 1);

      battery.batteryUse = BatteryUse.unrestricted;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Battery use: Unrestricted'), findsOneWidget);
    });

    testWidgets('Unrestricted folds the button and steps under "Still stops?"', (tester) async {
      battery.batteryUse = BatteryUse.unrestricted;
      await showPage(tester);
      expect(find.text('Still stops? See the steps'), findsOneWidget);
      expect(find.text('Open battery settings'), findsNothing);
      expect(find.text('Turn on “Autostart”.'), findsNothing);

      await tester.tap(find.text('Still stops? See the steps'));
      await tester.pumpAndSettle();
      expect(find.text('Open battery settings'), findsOneWidget);
      expect(find.text('Turn on “Autostart”.'), findsOneWidget);
      expect(find.byType(OutlinedButton), findsOneWidget);

      await tester.tap(find.text('Still stops? See the steps'));
      await tester.pumpAndSettle();
      expect(find.text('Open battery settings'), findsNothing);
    });

    testWidgets('the other states show the steps and the filled button at once', (tester) async {
      for (final use in [BatteryUse.optimised, BatteryUse.restricted, BatteryUse.unknown]) {
        battery.batteryUse = use;
        await showPage(tester);
        expect(find.text('Still stops? See the steps'), findsNothing, reason: '$use');
        expect(find.widgetWithText(FilledButton, 'Open battery settings'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('Restricted: the red button sits inside the card, none above the steps', (
      tester,
    ) async {
      battery.batteryUse = BatteryUse.restricted;
      await showPage(tester);
      final button = find.widgetWithText(FilledButton, 'Open battery settings');
      expect(find.text('Open battery settings'), findsOneWidget);
      expect(find.descendant(of: find.byType(BatteryStatusCard), matching: button), findsOneWidget);
      final style = tester.widget<FilledButton>(button).style!;
      final colors = Theme.of(tester.element(button)).colorScheme;
      expect(style.backgroundColor?.resolve({}), colors.error);
      expect(style.foregroundColor?.resolve({}), colors.onError);
      expect(style.minimumSize?.resolve({})?.height, 44);
      expect(
        tester.getBottomLeft(button).dy,
        lessThan(tester.getTopLeft(find.text('Steps for your phone')).dy),
      );

      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(battery.openCount, 1);
    });

    testWidgets('Restricted shows the battery_error icon, filled, in the error colour', (
      tester,
    ) async {
      battery.batteryUse = BatteryUse.restricted;
      await showPage(tester);
      final icon = tester.widget<Icon>(
        find.descendant(of: find.byType(BatteryStatusCard), matching: find.byType(Icon)).first,
      );
      final colors = Theme.of(tester.element(find.byType(BatteryStatusCard))).colorScheme;
      expect(icon.icon, AppIcons.batteryError);
      expect(icon.fill, 1);
      expect(icon.color, colors.error);
      expect(icon.size, 24);
    });

    testWidgets('Unrestricted: "Still stops?" names the phones with their own saver', (
      tester,
    ) async {
      battery.batteryUse = BatteryUse.unrestricted;
      await showPage(tester);
      expect(
        find.text('Xiaomi and some other phones have their own battery saver'),
        findsOneWidget,
      );
    });

    testWidgets('Optimised uses the amber caution card', (tester) async {
      battery.batteryUse = BatteryUse.optimised;
      await showPage(tester);
      final context = tester.element(find.byType(BatteryStatusCard));
      final card = tester.widget<Container>(
        find.descendant(of: find.byType(BatteryStatusCard), matching: find.byType(Container)).first,
      );
      expect((card.decoration! as BoxDecoration).color, AppColors.of(context).cautionContainer);
    });

    testWidgets('says so when no settings screen opens', (tester) async {
      battery.canOpenSettings = false;
      await showPage(tester);
      await tester.tap(find.text('Open battery settings'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Couldn’t open the battery settings'), findsOneWidget);
    });

    for (final scale in [1.0, 1.3, largeTextScale]) {
      testWidgets('brand names stay whole inside their buttons at text x$scale', (tester) async {
        await showPage(tester, textScale: scale);
        useS23Window(tester);
        await tester.pumpAndSettle();
        for (final brand in ['Samsung', 'Xiaomi', 'Pixel', 'Other']) {
          final label = find.text(brand);
          await tester.scrollUntilVisible(label, 200);
          expectTextWhole(
            tester,
            label,
            within: find.ancestor(of: label, matching: find.byType(InkWell)).first,
          );
        }
        expect(tester.takeException(), isNull);
      });
    }

    for (final (name, brightness, scale) in [
      ('dark', Brightness.dark, 1.0),
      ('200% text', Brightness.light, largeTextScale),
    ]) {
      testWidgets('lays out without overflow in $name', (tester) async {
        await showPage(tester, brightness: brightness, textScale: scale);
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(find.text('Check that it works'), 300);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
