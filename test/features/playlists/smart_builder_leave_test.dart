import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/song_facts_repository.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/features/playlists/smart/smart_builder_page.dart';
import 'package:music_player/features/playlists/smart/smart_builder_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import 'playlist_test_kit.dart';

/// Back from the rule builder: it asks before it drops a name or rules that are not saved.
void main() {
  setUpAll(loadAppFonts);

  final l10n = AppLocalizationsEn();
  const band = SmartRule(field: SmartField.artist, op: SmartOp.isAny, values: ['Made-Up Band']);
  const other = SmartRule(
    field: SmartField.artist,
    op: SmartOp.isAny,
    values: ['The Placeholders'],
  );

  SmartPlaylistRepository repositoryOf(AppDatabase db) => SmartPlaylistRepository(
    db,
    systemClock,
    SongFactsRepository(db, const LabelTuning(), const SongTagTuning()),
    const PlayTuning(),
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// The builder over a page with the button "Open"; [isSaved] edits a playlist with two rules.
  Future<AppDatabase> open(WidgetTester tester, {required bool isSaved}) async {
    usePhoneWindow(tester);
    final (
      db,
      id,
    ) = await tester.runAsync(() async {
          final (db, _) = await seededDatabase();
          return (db, isSaved ? await repositoryOf(db).create('Evenings', [band, other]) : null);
        })
        as (AppDatabase, int?);
    await tester.pumpWidget(
      pageApp(
        db,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => SmartBuilderPage(playlistId: id))),
            child: const Text('Open'),
          ),
        ),
        overrides: [
          libraryServiceProvider.overrideWithValue(FakeLibraryService()),
          aiEnabledProvider.overrideWithValue(true),
        ],
      ),
    );
    await tester.tap(find.text('Open'));
    await settle(tester);
    expect(find.byType(SmartBuilderPage), findsOneWidget);
    return db;
  }

  Future<void> goBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await settle(tester);
  }

  final question = find.text(l10n.ownProgressionDiscardTitle);
  final builder = find.byType(SmartBuilderPage);

  for (final isSaved in [false, true]) {
    final kind = isSaved ? 'saved' : 'new';
    testWidgets('$kind, nothing changed: Back closes at once', (tester) async {
      final db = await open(tester, isSaved: isSaved);
      await goBack(tester);
      expect(question, findsNothing);
      expect(builder, findsNothing);
      await closeDatabase(tester, db);
    });

    testWidgets('$kind, another name: Back asks, Keep editing stays, Discard leaves', (
      tester,
    ) async {
      final db = await open(tester, isSaved: isSaved);
      await tester.enterText(find.byType(TextField), 'Rainy days');
      await tester.pump();
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(question, findsOneWidget);
      expect(
        find.text(isSaved ? l10n.ownProgressionDiscardChangesBody : l10n.smartDiscardBody),
        findsOneWidget,
      );
      await tester.tap(find.text(l10n.ownProgressionKeepEditing));
      await settle(tester);
      expect(question, findsNothing);
      expect(find.text('Rainy days'), findsOneWidget);

      await goBack(tester);
      await tester.tap(find.text(l10n.ownProgressionDiscard));
      await settle(tester);
      expect(builder, findsNothing);
      final lists = await tester.runAsync(repositoryOf(db).all);
      expect([for (final list in lists!) list.name], [if (isSaved) 'Evenings']);
      await closeDatabase(tester, db);
    });
  }

  for (final isSaved in [false, true]) {
    testWidgets(
      'a full phone at Save (${isSaved ? 'saved' : 'new'}): says so, and Save works later',
      (tester) async {
        final db = await open(tester, isSaved: isSaved);
        await tester.enterText(find.byType(TextField), 'Rainy days');
        if (!isSaved) {
          ProviderScope.containerOf(
            tester.element(builder),
          ).read(smartBuilderViewModelProvider(null).notifier).putRule(null, band);
        }
        await tester.pump();
        await tester.runAsync(
          () => db.customStatement(
            'CREATE TRIGGER full BEFORE ${isSaved ? 'UPDATE' : 'INSERT'} ON smart_playlists '
            "BEGIN SELECT RAISE(ABORT, 'database or disk is full'); END",
          ),
        );
        final save = find.text(isSaved ? l10n.smartSaveChanges : l10n.smartSave);
        await tester.tap(save);
        await settle(tester);
        expect(find.text('Couldn’t save “Rainy days”. Try again.'), findsOneWidget);

        await goBack(tester);
        expect(question, findsOneWidget);
        await tester.tap(find.text(l10n.ownProgressionKeepEditing));
        await settle(tester);

        await tester.runAsync(() => db.customStatement('DROP TRIGGER full'));
        await tester.tap(save);
        await settle(tester);
        expect(builder, findsNothing);
        final lists = await tester.runAsync(repositoryOf(db).all);
        expect([for (final list in lists!) list.name], ['Rainy days']);
        await closeDatabase(tester, db);
      },
    );
  }

  for (final isUndone in [false, true]) {
    testWidgets('a removed rule${isUndone ? ' that came back with Undo' : ''}', (tester) async {
      final db = await open(tester, isSaved: true);
      await tester.tap(find.byTooltip(l10n.smartRemoveRule('Artist is Made-Up Band')));
      await tester.pump(const Duration(seconds: 1));
      if (isUndone) {
        await tester.tap(find.text('Undo'));
        await settle(tester);
      }
      await goBack(tester);
      expect(question, isUndone ? findsNothing : findsOneWidget);
      expect(builder, isUndone ? findsNothing : findsOneWidget);
      await closeDatabase(tester, db);
    });
  }

  testWidgets('what is wrong with the name is said in a language picked meanwhile', (tester) async {
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final german = lookupAppLocalizations(const Locale('de'));
    final db = await open(tester, isSaved: true);
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    await tester.tap(find.text(l10n.smartSaveChanges));
    await settle(tester);
    expect(find.text(l10n.playlistsNameEmpty), findsOneWidget);

    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    await settle(tester);
    expect(find.text(german.playlistsNameEmpty), findsOneWidget);
    expect(find.text(l10n.playlistsNameEmpty), findsNothing);
    await closeDatabase(tester, db);
  });

  testWidgets('Save closes the page without a question', (tester) async {
    final db = await open(tester, isSaved: true);
    await tester.enterText(find.byType(TextField), 'Rainy days');
    await tester.pump();
    await tester.tap(find.text(l10n.smartSaveChanges));
    await settle(tester);
    expect(question, findsNothing);
    expect(builder, findsNothing);
    await closeDatabase(tester, db);
  });

  testWidgets('Delete with unsaved changes closes the page without a question', (tester) async {
    final db = await open(tester, isSaved: true);
    await tester.enterText(find.byType(TextField), 'Rainy days');
    await tester.pump();
    await tester.tap(find.text(l10n.smartDelete));
    await settle(tester);
    expect(question, findsNothing);
    expect(builder, findsNothing);
    await closeDatabase(tester, db);
  });
}
