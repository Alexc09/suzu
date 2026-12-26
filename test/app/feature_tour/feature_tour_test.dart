import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/feature_tour/all_features_page.dart';
import 'package:music_player/app/feature_tour/feature_tour_page.dart';
import 'package:music_player/app/feature_tour/tour_picture_parts.dart';
import 'package:music_player/app/feature_tour/tour_pictures.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';
import 'package:music_player/features/music_map/page/town_view.dart';
import 'package:music_player/features/now_playing/chords/chord_name_text.dart';
import 'package:music_player/platform/now_playing_song.dart';

import '../../core/ui_test_kit.dart';

final _l10n = AppLocalizationsEn();

final List<String> _titles = [
  _l10n.featureTourAnalysisTitle,
  _l10n.featureTourMapTitle,
  _l10n.featureTourSmartTitle,
  _l10n.featureTourEffectsTitle,
  _l10n.featureTourChordsTitle,
  _l10n.featureTourSimilarTitle,
];

const Size _narrowPhone = Size(360, 780);

/// Upright and sideways: a small phone and a usual one.
const List<Size> _phones = [Size(360, 640), phoneSize, Size(640, 360), Size(915, 412)];

/// The tour opened over a page with the button "Open", as over the shell.
Future<void> _openTour(
  WidgetTester tester, {
  Size size = phoneSize,
  Brightness brightness = Brightness.light,
  double textScale = 1,
  bool disableAnimations = false,
}) async {
  usePhoneWindow(tester, size: size);
  await tester.pumpWidget(
    ProviderScope(
      // The map lights the house of the song playing.
      overrides: [nowPlayingSongProvider.overrideWith((_) => const Stream.empty())],
      child: themedApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(FeatureTourPage.route(context)),
            child: const Text('Open'),
          ),
        ),
        brightness: brightness,
        textScale: textScale,
        disableAnimations: disableAnimations,
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

Finder _dot(int number) =>
    find.bySemanticsLabel(_l10n.featureTourDot(number, _titles.length, _titles[number - 1]));

void _expectPage(int number) {
  for (final (index, title) in _titles.indexed) {
    expect(find.text(title), index == number - 1 ? findsOneWidget : findsNothing);
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('Next goes through the six pages, and "OK, let’s go" closes the tour', (
    tester,
  ) async {
    await _openTour(tester);
    for (var number = 1; number < _titles.length; number++) {
      _expectPage(number);
      expect(find.text('Skip'), findsOneWidget);
      expect(find.text('See all features'), findsNothing);
      await _tap(tester, find.text('Next'));
    }
    _expectPage(_titles.length);
    expect(find.text('Skip'), findsNothing);
    expect(find.text('Next'), findsNothing);
    await _tap(tester, find.text('OK, let’s go'));
    expect(find.byType(FeatureTourPage), findsNothing);
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('a dot goes to its page, forwards and back', (tester) async {
    final semantics = tester.ensureSemantics();
    await _openTour(tester);
    await _tap(tester, _dot(4));
    _expectPage(4);
    expect(
      tester.getSemantics(_dot(4)),
      isSemantics(isButton: true, isSelected: true, hasTapAction: true),
    );
    await _tap(tester, _dot(2));
    _expectPage(2);
    semantics.dispose();
  });

  testWidgets('a swipe changes the page, a short one does not', (tester) async {
    await _openTour(tester);
    final title = find.text(_titles.first);
    await tester.timedDrag(title, const Offset(-30, 0), const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    _expectPage(1);
    await tester.timedDrag(title, const Offset(-150, 0), const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    _expectPage(2);
    await tester.timedDrag(
      find.text(_titles[1]),
      const Offset(150, 0),
      const Duration(milliseconds: 200),
    );
    await tester.pumpAndSettle();
    _expectPage(1);
  });

  testWidgets('Android’s Back goes to the page before, and closes the tour on the first', (
    tester,
  ) async {
    await _openTour(tester);
    await _tap(tester, find.text('Next'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    _expectPage(1);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(FeatureTourPage), findsNothing);
  });

  testWidgets('Skip closes the tour', (tester) async {
    await _openTour(tester);
    await _tap(tester, find.text('Skip'));
    expect(find.byType(FeatureTourPage), findsNothing);
  });

  testWidgets('"See all features" takes the tour’s place, so Back leaves both', (tester) async {
    await _openTour(tester);
    await _tap(tester, _dot(_titles.length));
    await _tap(tester, find.text('See all features'));
    expect(find.byType(AllFeaturesPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AllFeaturesPage), findsNothing);
    expect(find.byType(FeatureTourPage), findsNothing);
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('the setup’s last message stands above Next', (tester) async {
    await _openTour(tester, size: _narrowPhone);
    showAppSnackBar(
      tester.element(find.text('Next')),
      message: _l10n.onboardingDoneAnalysingNow(1204),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final message = tester.getRect(find.text(_l10n.onboardingDoneAnalysingNow(1204)));
    expect(message.bottom, lessThan(tester.getRect(find.text('Next')).top));
    await _tap(tester, find.text('Next'));
    _expectPage(2);
  });

  for (final variant in themeVariants) {
    testWidgets('fits a narrow phone, with each chord name on one line: ${variant.name}', (
      tester,
    ) async {
      await _openTour(
        tester,
        size: _narrowPhone,
        brightness: variant.brightness,
        textScale: variant.textScale,
      );
      for (var number = 1; number <= _titles.length; number++) {
        await _tap(tester, _dot(number));
        _expectPage(number);
        expect(tester.takeException(), isNull);
        if (number != 5) continue;
        final names = find.byType(ChordNameText);
        expect(names, findsNWidgets(4));
        final heights = {
          for (var index = 0; index < 4; index++) tester.getSize(names.at(index)).height,
        };
        expect(heights.every((height) => height < 40), isTrue, reason: '$heights');
      }
    });
  }

  testWidgets('landscape shows the title and the buttons beside the picture', (tester) async {
    await _openTour(tester, size: Size(phoneSize.height, phoneSize.width));
    for (var number = 1; number <= _titles.length; number++) {
      await _tap(tester, _dot(number));
      final picture = tester.getRect(find.byType(TourPictureFrame));
      expect(picture.bottom, phoneSize.width);
      for (final beside in [find.text(_titles[number - 1]), find.byType(PillButton).first]) {
        expect(tester.getRect(beside).left, greaterThanOrEqualTo(picture.right));
      }
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('the new features have their pictures and texts', (tester) async {
    await _openTour(tester);
    await _tap(tester, _dot(2));
    expect(find.text(_l10n.featureTourMapText), findsOneWidget);
    expect(find.text('Songs play in the order you walk'), findsOneWidget);
    expect(tester.widget<TownView>(find.byType(TownView)).walkStops, hasLength(3));
    await _tap(tester, _dot(4));
    expect(find.text(_l10n.featureTourEffectsText), findsOneWidget);
    expect(find.text('Save as a song file'), findsOneWidget);
    await _tap(tester, _dot(5));
    expect(find.text(_l10n.featureTourChordsText), findsOneWidget);
    expect(find.text('1-5-6-4 ·\u00A0Axis\u00A0progression', findRichText: true), findsOneWidget);
    expect(find.text('5 places · tap one to play'), findsOneWidget);
  });

  testWidgets('a swipe that starts on the town changes the page', (tester) async {
    await _openTour(tester);
    await _tap(tester, _dot(2));
    await tester.timedDragFrom(
      tester.getCenter(find.byType(TownView)),
      const Offset(-150, 0),
      const Duration(milliseconds: 200),
    );
    await tester.pumpAndSettle();
    _expectPage(3);
  });

  testWidgets('with reduced motion the walk is there at once and nothing moves', (tester) async {
    await _openTour(tester, disableAnimations: true);
    await tester.tap(_dot(2));
    await tester.pump();
    expect(tester.widget<TownView>(find.byType(TownView)).walkStops, hasLength(3));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  for (final size in _phones) {
    for (final textScale in [1.0, largeTextScale]) {
      testWidgets('every page fits ${size.width} x ${size.height} at $textScale', (tester) async {
        await _openTour(tester, size: size, textScale: textScale);
        for (var number = 1; number <= _titles.length; number++) {
          await _tap(tester, _dot(number));
          expect(tester.takeException(), isNull);
          final button = tester.getRect(find.byType(PillButton).first);
          expect(button.bottom, lessThanOrEqualTo(size.height));
          if (size.width < size.height) continue;
          final frame = tester.getRect(find.byType(TourPictureFrame));
          expect(frame.overlaps(button), isFalse);
          expect(tester.getRect(find.byType(TourPictureParts)).bottom, lessThan(frame.bottom));
        }
      });
    }
  }
}
