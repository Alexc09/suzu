import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/data/logic/memory_periods.dart';
import 'package:music_player/features/stats/memories_format.dart';

void main() {
  for (final (language, title) in [
    ('en', 'November 2026'),
    ('fr', 'Novembre 2026'),
    ('es', 'Noviembre de 2026'),
    ('ru', 'Ноябрь 2026\u202fг.'),
    ('ja', '2026年11月'),
  ]) {
    testWidgets('the title of a month starts with a capital letter: $language', (tester) async {
      late String shown;
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              shown = memoryPageHeading(
                context,
                MemoryPeriod.monthOf(DateTime(2026, 11, 5)),
                today: DateTime(2026, 12, 28),
                listeningMs: null,
              ).title;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(shown, title);
    });
  }
}
