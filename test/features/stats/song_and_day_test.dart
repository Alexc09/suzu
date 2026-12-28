import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/features/stats/song_and_day.dart';

void main() {
  for (final (title, scale) in [
    ('Paper Lanterns', 1.0),
    ('A very long made-up title about the rain over the harbour at night', 1.0),
    ('Paper Lanterns', 2.0),
    ('A very long made-up title about the rain over the harbour at night', 2.0),
  ]) {
    testWidgets('the day is whole after "$title", text size $scale', (tester) async {
      const width = 340.0;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: SongAndDay(
                  title: title,
                  day: 'Dec 24, 2025',
                  style: const TextStyle(fontSize: 11),
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final day = find.text(' · Dec 24, 2025');
      expect(tester.getRect(day).right, lessThanOrEqualTo(width));
      expect(
        tester.renderObject<RenderParagraph>(day).didExceedMaxLines,
        isFalse,
        reason: 'the day is not cut',
      );
      expect(find.bySemanticsLabel('$title · Dec 24, 2025'), findsOneWidget);
    });
  }
}
