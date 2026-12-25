import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/features/music_map/home_card/music_map_home_card.dart';
import 'package:music_player/features/music_map/home_card/small_town_picture.dart';

import '../../../core/ui_test_kit.dart';

/// Give a folder to look at the pictures: `--dart-define=MAP_PICTURES=<folder>`.
const _pictureFolder = String.fromEnvironment('MAP_PICTURES');

final _l10n = AppLocalizationsEn();

void main() {
  setUpAll(loadAppFonts);

  Future<({Rect picture, Rect title, Rect line, Rect arrow})> show(
    WidgetTester tester, {
    required double textScale,
    Size window = phoneSize,
  }) async {
    usePhoneWindow(tester, size: window, pixelRatio: 3);
    await tester.pumpWidget(
      RepaintBoundary(
        child: themedApp(
          const Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: MusicMapHomeCard(hasAnalysedSongs: true),
            ),
          ),
          textScale: textScale,
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    return (
      picture: tester.getRect(find.byType(SmallTownPicture)),
      title: tester.getRect(find.text(_l10n.homeMapTitle)),
      line: tester.getRect(find.text(_l10n.homeMapLine)),
      arrow: tester.getRect(find.byIcon(AppIcons.chevronRight)),
    );
  }

  testWidgets('up to 115% text the words stand beside the picture', (tester) async {
    for (final textScale in const [1.0, 1.15]) {
      final card = await show(tester, textScale: textScale);
      expect(card.picture.size, const Size(88, 64));
      expect(card.title.left, card.picture.right + 14);
    }
  });

  // What Android gives for 130%, as it keeps the number in 32 bits.
  final android130 = Float32List.fromList([1.3]).single;

  for (final (name, textScale) in [('130%', 1.3), ('Android 130%', android130), ('200%', 2.0)]) {
    for (final width in const [320.0, 411.0]) {
      testWidgets('$name text, $width wide: picture over the full width, words under it', (
        tester,
      ) async {
        final card = await show(tester, textScale: textScale, window: Size(width, 640));
        const cardSides = 2 * (16 + 12);
        expect(card.picture.size, Size(width - cardSides, 64));
        expect(card.title.top, card.picture.bottom + 10);
        expect(card.title.left, card.picture.left);
        expect(card.arrow.right, card.picture.right);
        final words = card.title.expandToInclude(card.line);
        expect(card.arrow.center.dy, moreOrLessEquals(words.center.dy, epsilon: 0.5));
      });
    }
  }

  if (_pictureFolder.isNotEmpty) {
    for (final (name, textScale) in const [('130', 1.3), ('200', 2.0)]) {
      testWidgets('picture $name', (tester) async {
        await show(tester, textScale: textScale, window: const Size(411, 300));
        final page = tester.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
        await tester.runAsync(() async {
          final image = await page.toImage(pixelRatio: 3);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$_pictureFolder/home-card-$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      });
    }
  }
}
