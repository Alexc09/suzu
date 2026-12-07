import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/features/settings/car_section.dart';
import 'package:music_player/platform/fake_car_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  Widget app(
    FakeCarService car, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) => ProviderScope(
    overrides: [carServiceProvider.overrideWithValue(car)],
    child: themedApp(
      const Scaffold(body: SingleChildScrollView(child: CarSection())),
      brightness: brightness,
      textScale: textScale,
    ),
  );

  GlassSwitch autoPlaySwitch(WidgetTester tester) => tester.widget<GlassSwitch>(find.byType(GlassSwitch));

  for (final variant in themeVariants) {
    testWidgets('Car and Bluetooth in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        app(FakeCarService(), brightness: variant.brightness, textScale: variant.textScale),
      );
      await tester.pumpAndSettle();

      expect(find.text('Car and Bluetooth'), findsOneWidget);
      expect(find.text('Start playing when Bluetooth connects'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the switch is off by default and turning it on saves it', (tester) async {
    usePhoneWindow(tester);
    final car = FakeCarService();
    await tester.pumpWidget(app(car));
    await tester.pumpAndSettle();
    expect(autoPlaySwitch(tester).value, isFalse);

    await tester.tap(find.text('Start playing when Bluetooth connects'));
    await tester.pumpAndSettle();

    expect(autoPlaySwitch(tester).value, isTrue);
    expect(car.isAutoPlayOn, isTrue);
  });

  testWidgets('the switch shows what the phone saved', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app(FakeCarService(isAutoPlayOn: true)));
    await tester.pumpAndSettle();

    expect(autoPlaySwitch(tester).value, isTrue);
  });
}
