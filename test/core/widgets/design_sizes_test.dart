import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_color_theme.dart';
import 'package:music_player/core/theme/app_motion.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/widgets/app_bottom_nav.dart';
import 'package:music_player/core/widgets/app_top_bar.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/core/widgets/empty_state.dart';
import 'package:music_player/core/widgets/page_bar.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/core/widgets/settings_group.dart';
import 'package:music_player/core/widgets/tab_page_scaffold.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';

import '../ui_test_kit.dart';

/// Sizes taken from the design (design audit 2026-12-06c), so a later change does not drift.
void main() {
  setUpAll(loadAppFonts);

  testWidgets('page bar: a 44 circle 12 from the side, the title at 68, actions 4 apart', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      themedApp(
        PageScaffold(
          title: 'Sound mixes',
          actions: [
            IconButton(onPressed: () {}, tooltip: 'One', icon: const Icon(Icons.add)),
            IconButton(onPressed: () {}, tooltip: 'Two', icon: const Icon(Icons.add)),
          ],
          body: const SizedBox(),
        ),
      ),
    );
    expect(tester.getRect(find.byType(GlassPane)), const Rect.fromLTWH(12, 10, 44, 44));
    expect(tester.getTopLeft(find.text('Sound mixes')).dx, 68);
    final width = tester.getSize(find.byType(Scaffold).first).width;
    final one = tester.getRect(find.byTooltip('One'));
    final two = tester.getRect(find.byTooltip('Two'));
    expect(two.left - one.right, 4);
    expect(width - two.right, 12);
  });

  testWidgets('a page scrolls behind its bar, under a veil, and ends clear of the bottom bar', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      themedApp(
        PageScaffold(
          title: 'Playback',
          bottomBar: const PageBottomBar(child: SizedBox(height: 72, key: Key('button'))),
          body: PageListView(
            children: [for (var i = 0; i < 30; i++) SizedBox(key: ValueKey(i), height: 60)],
          ),
        ),
      ),
    );
    GlassVeilPane veil() => tester.widget<GlassVeilPane>(
      find.descendant(of: find.byType(PageBar), matching: find.byType(GlassVeilPane)),
    );
    expect(tester.getTopLeft(find.byKey(const ValueKey(0))).dy, 64);
    expect(tester.getTopLeft(find.byType(ListView)).dy, 0);
    expect((veil().kind, veil().isShown), (GlassKind.pageVeil, false));

    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(veil().isShown, isTrue);
    expect(
      tester.getRect(find.byKey(const ValueKey(29))).bottom,
      lessThanOrEqualTo(tester.getRect(find.byKey(const Key('button'))).top - 24),
    );
  });

  testWidgets('top bar: a 44 circle and an 88 × 44 capsule, 12 from the sides', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      themedApp(
        Align(
          alignment: Alignment.topCenter,
          child: AppTopBar(
            title: 'Stats',
            hasFixedTitle: true,
            onBack: () {},
            buttons: TopBarButtons.main,
          ),
        ),
      ),
    );
    final glass = find.byType(GlassPane);
    expect(tester.getRect(glass.first), const Rect.fromLTWH(12, 10, 44, 44));
    expect(tester.getRect(glass.last), const Rect.fromLTWH(412 - 12 - 88, 10, 88, 44));
    expect(tester.getTopLeft(find.text('Stats')).dx, 12 + 44 + 14);
    expect(tester.getSize(find.byType(AppTopBar)).height, 64, reason: 'the veil takes no room');
    await expectAccessibleTapTargets(tester);
  });

  testWidgets('bottom bar: 52 high, a 36 high drop 18 wider than the word each side', (
    tester,
  ) async {
    await tester.pumpWidget(
      themedApp(
        Align(
          alignment: Alignment.bottomCenter,
          child: AppBottomNav(
            labels: const ['Home', 'Library', 'Playlists'],
            selectedIndex: 1,
            onSelected: (_) {},
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(AppBottomNav)).height, 52);
    final word = tester.getRect(find.text('Library'));
    final drop = tester.getRect(
      find.ancestor(of: find.text('Library'), matching: find.byType(GlassDropTarget)),
    );
    expect(drop.height, 36);
    expect(drop.width, closeTo(word.width + 36, 0.01));
  });

  testWidgets('settings group: 13/1 label, 16 before the trailing part', (tester) async {
    await tester.pumpWidget(
      themedApp(
        const SettingsGroup(
          label: 'Playback',
          children: [
            SettingsRow(icon: Icons.tune, title: 'Gapless', trailing: Icon(Icons.chevron_right)),
          ],
        ),
      ),
    );
    expect(tester.getSize(find.text('Playback')).height, 13);
    final title = tester.getRect(find.text('Gapless'));
    final textColumnEnd = tester.getTopRight(
      find.ancestor(of: find.text('Gapless'), matching: find.byType(Expanded)).first,
    );
    expect(tester.getTopLeft(find.byIcon(Icons.chevron_right)).dx - textColumnEnd.dx, 16);
    expect(title.left, greaterThan(0));
  });

  testWidgets('a full-width below part spans the row under the icon', (tester) async {
    await tester.pumpWidget(
      themedApp(
        const SettingsRow(
          icon: Icons.palette,
          title: 'Colour theme',
          isBelowFullWidth: true,
          below: SizedBox(height: 40, key: Key('tiles')),
        ),
      ),
    );
    final row = tester.getRect(find.byType(SettingsRow));
    final tiles = tester.getRect(find.byKey(const Key('tiles')));
    expect(tiles.left - row.left, 16);
    expect(row.right - tiles.right, 16);
  });

  testWidgets('sheet actions share the row equally, 16 from the sheet sides', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      themedApp(
        Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: BottomSheetFrame(
              title: 'Restore',
              footer: SheetActions(
                children: [
                  PillButton(label: 'Cancel', style: PillButtonStyle.tonal, onPressed: () {}),
                  PillButton(label: 'Restore', onPressed: () {}),
                ],
              ),
              child: const SizedBox(height: 40),
            ),
          ),
        ),
      ),
    );
    final width = tester.getSize(find.byType(Scaffold).first).width;
    final cancel = tester.getRect(find.widgetWithText(FilledButton, 'Cancel'));
    final restore = tester.getRect(find.widgetWithText(FilledButton, 'Restore'));
    expect(cancel.width, restore.width);
    expect(restore.left - cancel.right, 8);
    expect(width - restore.right, 16);
  });

  testWidgets('empty state stacks its buttons, 20 apart', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      themedApp(
        EmptyState(
          icon: Icons.music_note,
          title: 'No songs found',
          actions: [
            PillButton(label: 'Choose folders', onPressed: () {}),
            PillButton(label: 'Scan again', style: PillButtonStyle.outline, onPressed: () {}),
          ],
        ),
      ),
    );
    final first = tester.getRect(find.widgetWithText(FilledButton, 'Choose folders'));
    final second = tester.getRect(find.widgetWithText(OutlinedButton, 'Scan again'));
    expect(second.top - first.bottom, 20);
    expect(first.center.dx, closeTo(second.center.dx, 0.01));
  });

  testWidgets('empty state can wrap its buttons in one row with its own padding and gap', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      themedApp(
        EmptyState(
          icon: Icons.search_off,
          title: 'Nothing',
          message: 'Try again',
          padding: const EdgeInsets.fromLTRB(28, 40, 28, 16),
          actionsGap: 16,
          wrapsActions: true,
          actions: [
            PillButton(label: 'Switch', onPressed: () {}),
            PillButton(label: 'Clear', style: PillButtonStyle.outline, onPressed: () {}),
          ],
        ),
      ),
    );
    final first = tester.getRect(find.widgetWithText(FilledButton, 'Switch'));
    final second = tester.getRect(find.widgetWithText(OutlinedButton, 'Clear'));
    expect(first.center.dy, closeTo(second.center.dy, 0.01));
    expect(second.left - first.right, 8);
    final message = tester.getRect(find.text('Try again'));
    expect(first.top - message.bottom, 16);
    expect(tester.getTopLeft(find.byIcon(Icons.search_off)).dy, greaterThanOrEqualTo(40));
  });

  testWidgets('sheet subtitle: a prominent intro may take four lines at 14 / 20', (tester) async {
    usePhoneWindow(tester);
    final text = List.filled(40, 'word').join(' ');
    await tester.pumpWidget(
      themedApp(
        Scaffold(
          body: BottomSheetFrame(
            title: 'Fix',
            subtitle: text,
            subtitleMaxLines: 4,
            isSubtitleProminent: true,
            child: const SizedBox(),
          ),
        ),
      ),
    );
    final widget = tester.widget<Text>(find.text(text));
    expect(widget.maxLines, 4);
    expect(widget.style!.fontSize, 14);
    expect(widget.style!.height! * 14, closeTo(20, 0.01));
  });

  testWidgets('a snackbar is glass, 48 high, moves and grows in, and leaves without fading', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      themedApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppSnackBar(context, message: 'Removed', onUndo: () {}),
            child: const Text('show'),
          ),
        ),
      ),
    );
    final glass = find.byWidgetPredicate(
      (widget) => widget is GlassPane && widget.kind == GlassKind.snackbar,
    );
    double opacity() => tester
        .widgetList<FadeTransition>(find.ancestor(of: glass, matching: find.byType(FadeTransition)))
        .fold(1, (all, fade) => all * fade.opacity.value);
    await tester.tap(find.text('show'));
    await tester.pump();
    final start = tester.getRect(glass);
    expect(opacity(), 1);
    await tester.pumpAndSettle();
    final shown = tester.getRect(glass);
    expect(shown.height, 48);
    expect(
      (shown.left, tester.view.physicalSize.width / tester.view.devicePixelRatio - shown.right),
      (12, 12),
    );
    expect(start.width / shown.width, moreOrLessEquals(0.9, epsilon: 0.01));
    expect(start.center.dy - shown.center.dy, moreOrLessEquals(24, epsilon: 0.5));

    await tester.pump(AppMotion.snackbarVisible);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 120));
    expect(opacity(), 1);
    expect(tester.getRect(glass).width, lessThan(shown.width));
    await tester.pumpAndSettle();
    expect(glass, findsNothing);
  });

  testWidgets('a snackbar floats 8 above what is under it', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(AppColorTheme.tonal, Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAppSnackBar(context, message: 'Removed'),
              child: const Text('show'),
            ),
          ),
          bottomNavigationBar: const SizedBox(height: 100, key: Key('bars')),
        ),
      ),
    );
    await tester.tap(find.text('show'));
    await tester.pumpAndSettle();
    // The SnackBar widget includes its margin; measure its card.
    final snack = tester.getRect(
      find.descendant(of: find.byType(SnackBar), matching: find.byType(GlassPane)),
    );
    final bars = tester.getRect(find.byKey(const Key('bars')));
    expect(bars.top - snack.bottom, 8);
  });

  testWidgets('large title subtitle: 14/20, 6 under the title, 18 above the next part', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      themedApp(
        const Column(
          children: [
            LargePageTitle('Quiet focus', subtitle: 'Smart playlist'),
            SizedBox(height: 10, key: Key('next')),
          ],
        ),
      ),
    );
    final title = tester.getRect(find.text('Quiet focus'));
    final sub = tester.getRect(find.text('Smart playlist'));
    expect(sub.top - title.bottom, 6);
    expect(sub.height, 20);
    expect(tester.getTopLeft(find.byKey(const Key('next'))).dy - sub.bottom, 18);
  });
}
