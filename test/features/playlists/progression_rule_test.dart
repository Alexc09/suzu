import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/option_rows.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/chords/library_progressions.dart';
import 'package:music_player/data/logic/song_filter.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/features/playlists/smart/rule_sheet.dart';
import 'package:music_player/features/playlists/smart/smart_wording.dart';

import '../../core/ui_test_kit.dart';
import '../../data/chords/library_progressions_kit.dart';

/// The rule sheet of "Chord progression".
void main() {
  setUpAll(loadAppFonts);

  Future<void> openSheet(
    WidgetTester tester,
    Map<int, Set<String>> names, {
    List<String> picked = const [],
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    usePhoneWindow(tester);
    final library = SmartLibrary(
      songs: [
        for (var id = 1; id <= 4; id++)
          LibrarySong(
            id: id,
            mediaStoreId: id,
            title: 'Song $id',
            artist: 'Artist',
            album: 'Album',
            relativePath: 'Music/',
            durationMs: 200000,
            dateAddedSec: 1700000000,
          ),
      ],
      labels: SmartLibrary.empty.labels,
      factsBySongId: const {},
      progressions: LibraryProgressions(namesBySongId: names),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          smartLibraryProvider.overrideWith((ref) async => library),
          knownProgressionsProvider.overrideWithValue(realKnownProgressions),
          isAnalysisRunningProvider.overrideWithValue(false),
        ],
        child: themedApp(
          Scaffold(
            body: RuleSheet(
              rule: SmartRule(field: SmartField.progression, op: SmartOp.isAny, values: picked),
              isNew: true,
              otherRules: const [],
            ),
          ),
          brightness: brightness,
          textScale: textScale,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  const names = {
    1: {'axis'},
    2: {'axis', 'turnaround'},
    3: <String>{},
  };

  for (final variant in themeVariants) {
    testWidgets('lists the names with their songs, and a tick moves nothing (${variant.name})', (
      tester,
    ) async {
      await openSheet(tester, names, brightness: variant.brightness, textScale: variant.textScale);
      expect(find.text('Only your 3 songs with chords can match.'), findsOneWidget);
      List<String> rows() => [
        for (final row in tester.widgetList<OptionRow>(find.byType(OptionRow))) row.title,
      ];
      const inOrder = ['1-5-6-4 · Axis progression', '1-6-2-5 · Turnaround'];
      expect(rows(), inOrder);
      await tester.ensureVisible(find.text(inOrder.last));
      await tester.tap(find.text(inOrder.last));
      await tester.pumpAndSettle();
      expect(rows(), inOrder);
      expect(find.textContaining('song matches', findRichText: true), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('without songs with chords it says how to get them, with nothing to pick', (
    tester,
  ) async {
    await openSheet(tester, const {});
    expect(find.textContaining('No songs have chords yet'), findsOneWidget);
    expect(find.byType(OptionRow), findsNothing);
    expect(find.byType(FilterChip), findsNothing);
  });

  testWidgets('a name this app does not know can be unticked', (tester) async {
    await openSheet(tester, names, picked: ['fromANewerApp']);
    await tester.tap(find.text('Unknown progression'));
    await tester.pumpAndSettle();
    expect(find.text('Pick at least one to see how many songs match'), findsOneWidget);
  });

  test('the rule in plain words', () {
    const rule = SmartRule(
      field: SmartField.progression,
      op: SmartOp.isAny,
      values: ['axis', 'turnaround'],
    );
    expect(
      SmartWording(AppLocalizationsEn()).ruleText(rule),
      'Chord progression is Axis progression or Turnaround',
    );
  });
}
