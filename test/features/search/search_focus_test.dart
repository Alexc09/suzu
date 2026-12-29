import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/search/search_actions.dart';
import 'package:music_player/features/search/search_lyrics_source.dart';
import 'package:music_player/features/search/search_page.dart';
import 'package:music_player/features/search/search_widgets.dart';

import '../../core/ui_test_kit.dart';
import '../playlists/playlist_test_kit.dart';
import 'search_test_kit.dart';

/// Keyboard rule (R1-D09): the field takes focus the first time the Search tab is shown with an
/// empty query, and never again when you come back to the page.
void main() {
  setUpAll(loadAppFonts);

  /// Shows the Search page inside a TickerMode that [isTabShown] switches, like the app's tabs.
  Future<ValueNotifier<bool>> showSearchTab(
    WidgetTester tester, {
    bool startsShown = true,
    SearchActions actions = const SearchActions(),
  }) async {
    usePhoneWindow(tester);
    final (db, _) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    addTearDown(() => closeDatabase(tester, db));
    final isTabShown = ValueNotifier(startsShown);
    addTearDown(isTabShown.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          searchOnTestThread,
          searchFactsOnTestThread,
          searchLyricsSourceProvider.overrideWithValue(const FixedSearchLyrics([])),
          searchActionsProvider.overrideWithValue(actions),
        ],
        child: themedApp(
          ValueListenableBuilder<bool>(
            valueListenable: isTabShown,
            builder: (context, isShown, child) => TickerMode(enabled: isShown, child: child!),
            child: const SearchPage(),
          ),
        ),
      ),
    );
    await settle(tester);
    return isTabShown;
  }

  bool fieldHasFocus(WidgetTester tester) =>
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus;

  testWidgets('a hidden Search tab does not take focus; it does when first shown, empty', (
    tester,
  ) async {
    final isTabShown = await showSearchTab(tester, startsShown: false);
    expect(fieldHasFocus(tester), isFalse);
    isTabShown.value = true;
    await settle(tester);
    expect(fieldHasFocus(tester), isTrue);
  });

  testWidgets('switching tabs away and back does not bring the keyboard back', (tester) async {
    final isTabShown = await showSearchTab(tester);
    await tester.enterText(find.byType(TextField), 'glass');
    await settle(tester);
    expect(fieldHasFocus(tester), isTrue);

    isTabShown.value = false;
    await settle(tester);
    expect(fieldHasFocus(tester), isFalse);
    isTabShown.value = true;
    await settle(tester);
    expect(fieldHasFocus(tester), isFalse);
  });

  // Phone 2026-12-21: a focused field with the keyboard closed blinks its cursor twice a second,
  // so Android drops the screen to 24 Hz, and Back then left Search at that rate.
  testWidgets('closing the keyboard ends typing in the field; tapping it types again', (
    tester,
  ) async {
    await showSearchTab(tester);
    expect(fieldHasFocus(tester), isTrue);
    addTearDown(tester.view.resetViewInsets);
    for (final keyboardHeight in [120.0, 300.0]) {
      tester.view.viewInsets = FakeViewPadding(bottom: keyboardHeight);
      await tester.pump();
    }
    expect(fieldHasFocus(tester), isTrue);

    tester.view.viewInsets = FakeViewPadding.zero;
    await settle(tester);
    expect(fieldHasFocus(tester), isFalse);
    await tester.tap(find.byType(TextField));
    await settle(tester);
    expect(fieldHasFocus(tester), isTrue);
  });

  testWidgets('× after the keyboard was closed clears the words and types again', (tester) async {
    await showSearchTab(tester);
    addTearDown(tester.view.resetViewInsets);
    await tester.enterText(find.byType(TextField), 'glass');
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await settle(tester);
    tester.view.viewInsets = FakeViewPadding.zero;
    await settle(tester);
    expect(fieldHasFocus(tester), isFalse);

    await tester.tap(find.byTooltip('Clear search'));
    await settle(tester);
    expect(find.text('glass'), findsNothing);
    expect(fieldHasFocus(tester), isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
  });

  // User, 2026-12-29: "when I search for a song and I click one of the songs, the keyboard should
  // close".
  testWidgets('a tap on a song result plays it and closes the keyboard', (tester) async {
    final played = <int>[];
    await showSearchTab(tester, actions: SearchActions(onPlaySong: played.add));
    await tester.enterText(find.byType(TextField), 'glass');
    await settle(tester);
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.tap(find.byType(SearchResultRow).first);
    await settle(tester);
    expect(played, hasLength(1));
    expect(fieldHasFocus(tester), isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.byType(SearchResultRow), findsWidgets, reason: 'the results stay');
  });

  testWidgets('Back from a page opened from the results does not focus the field again', (
    tester,
  ) async {
    await showSearchTab(tester);
    await tester.enterText(find.byType(TextField), 'glass');
    await settle(tester);
    expect(fieldHasFocus(tester), isTrue);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('Result'))));
    await tester.pumpAndSettle();
    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.text('Result'), findsNothing);
    expect(fieldHasFocus(tester), isFalse);
    // Tapping the field still opens the keyboard.
    await tester.tap(find.byType(TextField));
    await settle(tester);
    expect(fieldHasFocus(tester), isTrue);
  });
}
