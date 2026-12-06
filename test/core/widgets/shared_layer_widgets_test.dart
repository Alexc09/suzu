import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/page_bar.dart';
import 'package:music_player/core/widgets/settings_group.dart';
import 'package:music_player/core/widgets/tab_page_scaffold.dart';

import '../ui_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final variant in themeVariants) {
    testWidgets('page bar: back pops the page, title on one line · ${variant.name}', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        themedApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const Scaffold(
                    appBar: PageBar(title: 'Calm evening mix with a very long name that goes on'),
                    body: SizedBox.shrink(),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
          brightness: variant.brightness,
          textScale: variant.textScale,
          disableAnimations: true,
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectAccessibleTapTargets(tester);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(PageBar), findsNothing);
    });

    testWidgets('settings group and row lay out and pass taps · ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      var taps = 0;
      await tester.pumpWidget(
        themedApp(
          SingleChildScrollView(
            child: SettingsGroup(
              label: 'Look',
              children: [
                SettingsRow(
                  icon: AppIcons.contrast,
                  title: 'Contrast',
                  subtitle: 'Standard',
                  onTap: () => taps++,
                ),
                SettingsSwitchRow(
                  icon: AppIcons.formatPaint,
                  title: 'Colour theme',
                  value: true,
                  onChanged: (_) {},
                ),
              ],
            ),
          ),
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Contrast'));
      expect(taps, 1);
      expect(find.bySemanticsLabel('Look'), findsOneWidget);
    });
  }

  testWidgets('a pinned header stays under the top bar and tints with it', (tester) async {
    usePhoneWindow(tester);
    const fieldKey = Key('search field');
    await tester.pumpWidget(
      themedApp(
        TabPageScaffold(
          title: 'Search',
          slivers: [
            const SliverToBoxAdapter(child: LargePageTitle('Search')),
            const TabPagePinnedHeader(child: SizedBox(key: fieldKey, height: 56)),
            SliverList.builder(
              itemCount: 60,
              itemBuilder: (_, index) => SizedBox(height: 56, child: Text('Song $index')),
            ),
          ],
        ),
      ),
    );
    final topBefore = tester.getTopLeft(find.byKey(fieldKey)).dy;
    final colors = Theme.of(tester.element(find.byKey(fieldKey))).colorScheme;
    Color? headerColor() =>
        (tester
                    .widget<AnimatedContainer>(
                      find.ancestor(
                        of: find.byKey(fieldKey),
                        matching: find.byType(AnimatedContainer),
                      ),
                    )
                    .decoration
                as BoxDecoration?)
            ?.color;
    expect(headerColor(), colors.surface);

    await tester.drag(find.text('Song 3'), const Offset(0, -1500));
    await tester.pumpAndSettle();

    final topAfter = tester.getTopLeft(find.byKey(fieldKey)).dy;
    final safeTop = MediaQuery.paddingOf(tester.element(find.byType(TabPageScaffold))).top;
    final topBarBottom = safeTop + AppSizes.topBarHeight;
    expect(topAfter, lessThan(topBefore), reason: 'it scrolled up with the title first');
    expect(topAfter, topBarBottom, reason: 'then it stopped right under the top bar');
    expect(find.text('Song 0'), findsNothing);
    expect(headerColor(), colors.surfaceContainer, reason: 'tinted like the scrolled top bar');
  });

  // Review R1-B13: with a sheet open over the Library root, the top bar swapped its title for a
  // Back arrow (the navigator could pop the sheet, not the page).
  testWidgets('a main tab shows no Back while a sheet is open over it', (tester) async {
    usePhoneWindow(tester);
    final rebuild = ValueNotifier(0);
    addTearDown(rebuild.dispose);
    await tester.pumpWidget(
      themedApp(
        ValueListenableBuilder<int>(
          valueListenable: rebuild,
          builder: (context, count, _) => TabPageScaffold(
            title: 'Library',
            slivers: [
              SliverToBoxAdapter(
                child: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      builder: (_) => const SizedBox(height: 200, child: Text('Sheet')),
                    ),
                    child: Text('Open $count'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.byTooltip('Back'), findsNothing);

    await tester.tap(find.text('Open 0'));
    await tester.pumpAndSettle();
    rebuild.value++;
    await tester.pump();

    expect(find.text('Sheet'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);
  });

  // Review R1-D07: the Library root rebuilt while a style page was open over it (a label hidden,
  // the phone rotated) and kept a dead Back arrow after that page closed.
  testWidgets('a main tab rebuilt under a pushed page shows no Back once that page closes', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final rebuild = ValueNotifier(0);
    addTearDown(rebuild.dispose);
    await tester.pumpWidget(
      themedApp(
        ValueListenableBuilder<int>(
          valueListenable: rebuild,
          builder: (context, count, _) => TabPageScaffold(
            title: 'Library',
            slivers: [
              SliverToBoxAdapter(
                child: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const Scaffold(body: Text('Style page')),
                      ),
                    ),
                    child: Text('Open $count'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open 0'));
    await tester.pumpAndSettle();
    rebuild.value++;
    await tester.pump();
    Navigator.of(tester.element(find.text('Style page'))).pop();
    await tester.pumpAndSettle();

    expect(find.text('Open 1'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);
  });

  test('the AI switch is on unless the app overrides it', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(aiEnabledProvider), isTrue);

    final overridden = ProviderContainer(overrides: [aiEnabledProvider.overrideWithValue(false)]);
    addTearDown(overridden.dispose);
    expect(overridden.read(aiEnabledProvider), isFalse);
  });
}
