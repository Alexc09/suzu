import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/features/desk/desk_play_sign.dart';
import 'package:music_player/features/desk/desk_scenes.dart';

import '../../core/ui_test_kit.dart';
import 'desk_scene_test_kit.dart';

/// What every scene of "Suzu on your desk" must do; a new scene is checked by being in the list.
void main() {
  setUpAll(loadAppFonts);

  test('every scene has its own id and name, and the record player is first', () {
    final l10n = AppLocalizationsEn();
    expect(deskScenes.first.id, 'record');
    expect({for (final scene in deskScenes) scene.id}, hasLength(deskScenes.length));
    expect({for (final scene in deskScenes) scene.name(l10n)}, hasLength(deskScenes.length));
  });

  const windows = [Size(412, 915), Size(360, 640), Size(800, 1280)];
  const looks = [
    (name: 'playing', isPlaying: true, isNight: false, title: 'Paper Boats', hasBadCover: false),
    (name: 'paused', isPlaying: false, isNight: false, title: 'Paper Boats', hasBadCover: false),
    (name: 'at night', isPlaying: true, isNight: true, title: 'Paper Boats', hasBadCover: false),
    (
      name: 'long title',
      isPlaying: true,
      isNight: false,
      title: longJapaneseTitle,
      hasBadCover: false,
    ),
    (
      name: 'broken cover',
      isPlaying: true,
      isNight: false,
      title: 'Paper Boats',
      hasBadCover: true,
    ),
  ];

  for (final scene in deskScenes) {
    group(scene.id, () {
      for (final look in looks) {
        testWidgets('${look.name}: all words lie in the window, at every size', (tester) async {
          final song = DeskTestSong();
          for (final window in windows) {
            for (final isUpright in [true, false]) {
              for (final textScale in [1.0, largeTextScale, 3.0]) {
                final size = isUpright ? window : window.flipped;
                usePhoneWindow(tester, size: size);
                await tester.pumpWidget(
                  deskApp(
                    scene,
                    song.data(
                      title: look.title,
                      coverBytes: look.hasBadCover ? Uint8List.fromList([1, 2, 3]) : null,
                      isPlaying: look.isPlaying,
                      isNight: look.isNight,
                      isUpright: isUpright,
                    ),
                    textScale: textScale,
                    is24Hour: false,
                  ),
                );
                await tester.pump();
                expect(tester.takeException(), isNull);
                _expectWordsApart(tester, Offset.zero & size, '$size at $textScale');
              }
            }
          }
          await tester.pumpWidget(const SizedBox());
        });
      }

      testWidgets('an unknown artist leaves no empty line', (tester) async {
        usePhoneWindow(tester);
        await tester.pumpWidget(deskApp(scene, DeskTestSong().data(artist: '', isPlaying: false)));
        expect(find.text(''), findsNothing);
      });

      testWidgets('nothing ticks and nothing is painted while it does not move', (tester) async {
        usePhoneWindow(tester);
        final song = DeskTestSong();
        for (final data in [song.data(isPlaying: false), song.data(isMoving: false)]) {
          await tester.pumpWidget(deskApp(scene, data));
          await pumpFrames(tester, const Duration(seconds: 2));
          expect(tester.binding.hasScheduledFrame, isFalse);
          expect(tester.binding.transientCallbackCount, 0);
          expect(await countPaints<RenderObject>(tester, const Duration(seconds: 3)), 0);
        }
        // A timer that still runs would fail the test at its end: the scene stays on screen.
      });

      testWidgets('a small picture says nothing to a screen reader', (tester) async {
        final semantics = tester.ensureSemantics();
        usePhoneWindow(tester);
        final data = DeskTestSong().data(isMoving: false);
        await tester.pumpWidget(deskApp(scene, data));
        expect(find.bySemanticsLabel(RegExp('Paper Boats')), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(deskApp(scene, data, isSmallPicture: true));
        expect(find.bySemanticsLabel(RegExp('Paper Boats')), findsNothing);
        semantics.dispose();
      });
    });
  }
}

/// No text is outside [window], and no two texts lie over each other. The play sign lies over the
/// cover on purpose.
void _expectWordsApart(WidgetTester tester, Rect window, String reason) {
  final onSign = find
      .descendant(of: find.byType(DeskPlaySign), matching: find.byType(RichText))
      .evaluate()
      .toSet();
  final places = [
    for (final text in find.byType(RichText).evaluate())
      if (!onSign.contains(text)) _placeOf(text),
  ];
  for (final (index, place) in places.indexed) {
    expect(window.contains(place.topLeft), isTrue, reason: reason);
    expect(window.contains(place.bottomRight), isTrue, reason: reason);
    for (final other in places.skip(index + 1)) {
      expect(place.deflate(0.5).overlaps(other.deflate(0.5)), isFalse, reason: reason);
    }
  }
}

Rect _placeOf(Element text) {
  final box = text.renderObject! as RenderBox;
  return MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size);
}
