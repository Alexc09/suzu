import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/data/logic/song_filter.dart';
import 'package:music_player/shared/song_lists/filter_rating.dart';

import '../../core/ui_test_kit.dart';

/// The star's size at [ms] of the design's pop: `@keyframes pop { 30% { scale: 1.35; } }`, 520 ms,
/// each part eased with `cubic-bezier(.34, 1.4, .5, 1)`.
double designScale(int ms) {
  const ease = Cubic(0.34, 1.4, 0.5, 1);
  const growMs = 156;
  const popMs = 520;
  if (ms >= popMs) return 1;
  if (ms < growMs) return 1 + 0.35 * ease.transform(ms / growMs);
  return 1.35 - 0.35 * ease.transform((ms - growMs) / (popMs - growMs));
}

void main() {
  Future<void> pumpStars(WidgetTester tester, {bool isReduced = false}) async {
    int? picked;
    final counts = countFilterChips(
      songs: const [],
      tagsBySongId: const {},
      starsBySongId: const {},
      selection: FilterSelection.none.tapStar(1),
    );
    await tester.pumpWidget(
      themedApp(
        MediaQuery(
          key: UniqueKey(),
          data: MediaQueryData(disableAnimations: isReduced),
          child: StatefulBuilder(
            builder: (context, setState) => FilterRatingPicker(
              // Starts with a star, because a list without rated songs shows none.
              minStars: picked ?? 5,
              counts: counts,
              onTapStar: (stars) => setState(() => picked = stars),
              onClear: () {},
            ),
          ),
        ),
      ),
    );
  }

  List<double> scales(WidgetTester tester) => [
    for (var i = 0; i < 5; i++)
      tester
          .widget<ScaleTransition>(
            find
                .ancestor(
                  of: find.byIcon(AppIcons.star).at(i),
                  matching: find.byType(ScaleTransition),
                )
                .first,
          )
          .scale
          .value,
  ];

  testWidgets('only the tapped star pops, as in the design, also after a slow frame', (
    tester,
  ) async {
    await pumpStars(tester);
    for (final star in [3, 1]) {
      await tester.tap(find.byIcon(AppIcons.star).at(star));
      await tester.pump(const Duration(milliseconds: 16));
      // The frame that filters the songs took long.
      await tester.pump(const Duration(milliseconds: 300));
      for (var ms = 0; ms <= 560; ms += 20) {
        for (final (index, scale) in scales(tester).indexed) {
          expect(scale, closeTo(index == star ? designScale(ms) : 1, 0.005), reason: '$index, $ms');
        }
        await tester.pump(const Duration(milliseconds: 20));
      }
    }
  });

  testWidgets('no pop with reduced motion', (tester) async {
    await pumpStars(tester, isReduced: true);
    await tester.tap(find.byIcon(AppIcons.star).at(2));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(scales(tester), everyElement(1));
    }
  });
}
