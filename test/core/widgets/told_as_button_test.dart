import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/mini_player.dart';
import 'package:music_player/core/widgets/settings_group.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/core/widgets/song_row.dart';

import '../ui_test_kit.dart';
import 'sample_widgets.dart';

/// VoiceOver and TalkBack say "button" for what opens or plays something, and only for that.
void main() {
  Future<void> show(WidgetTester tester, Widget child) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(themedApp(Scaffold(body: child)));
  }

  testWidgets('a song row is a button, and its ⋮ another one', (tester) async {
    var moreTaps = 0;
    await show(
      tester,
      Align(
        alignment: Alignment.topCenter,
        child: SongRow(
          title: 'Made-up Song',
          artist: 'Made-up Artist',
          duration: const Duration(minutes: 3),
          cover: const CoverArt(seedKey: '1', title: 'Made-up Song'),
          onTap: () {},
          onMore: () => moreTaps++,
        ),
      ),
    );
    final row = tester.getSemantics(find.text('Made-up Song'));
    expect(
      row,
      isSemantics(label: 'Made-up Song\nMade-up Artist\n3:00', isButton: true, hasTapAction: true),
    );
    final more = tester.getSemantics(find.byType(IconButton));
    expect(more.id, isNot(row.id));
    expect(more, isSemantics(tooltip: 'More for Made-up Song', isButton: true, hasTapAction: true));
    tester.semantics.performAction(
      find.semantics.byPredicate((node) => node.id == more.id),
      SemanticsAction.tap,
    );
    expect(moreTaps, 1);
  });

  testWidgets('the mini player is a button, and Pause and the speed badge are their own', (
    tester,
  ) async {
    await show(
      tester,
      Align(
        alignment: Alignment.topCenter,
        child: MiniPlayer(
          state: miniPlayerSample,
          progress: miniPlayerSampleProgress,
          speedBadge: '1.25×',
          onSpeedBadgeTap: () {},
          onOpen: () {},
          onPlayPause: () {},
          onSkipNext: () {},
          onSkipPrevious: () {},
        ),
      ),
    );
    final open = tester.getSemantics(find.text(miniPlayerSample.title));
    expect(open, isSemantics(isButton: true, hasTapAction: true));
    expect(open.label, startsWith('Open Now playing'));
    final play = tester.getSemantics(find.byType(IconButton));
    final badge = tester.getSemantics(find.text('1.25×'));
    expect({open.id, play.id, badge.id}, hasLength(3));
    expect(play, isSemantics(isButton: true, hasTapAction: true));
    expect(badge, isSemantics(hasTapAction: true));
  });

  testWidgets('a row that opens something is a button; one without a tap is not', (tester) async {
    await show(
      tester,
      OptionList(
        children: [
          OptionRow(icon: AppIcons.palette, title: 'Theme', subtitle: 'Dark', onTap: () {}),
          const OptionRow(title: 'Size', subtitle: '3 MB'),
        ],
      ),
    );
    expect(
      tester.getSemantics(find.text('Theme')),
      isSemantics(label: 'Theme\nDark', isButton: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.text('Size')),
      isSemantics(label: 'Size\n3 MB', isButton: false, hasTapAction: false),
    );
  });

  testWidgets('a row with a switch or a radio is no button', (tester) async {
    await show(
      tester,
      RadioGroup<int>(
        groupValue: 0,
        onChanged: (_) {},
        child: OptionList(
          children: [
            SettingsSwitchRow(title: 'Gapless', value: true, onChanged: (_) {}),
            OptionRadioRow<int>(value: 0, isPicked: true, title: 'Fast', onPicked: (_) {}),
          ],
        ),
      ),
    );
    expect(
      tester.getSemantics(find.text('Gapless')),
      isSemantics(isButton: false, hasToggledState: true, isToggled: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.text('Fast')),
      isSemantics(isButton: false, hasCheckedState: true, isChecked: true, hasTapAction: true),
    );
  });
}
