import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/playlist_import/playlist_file_parser.dart';
import 'package:music_player/data/playlist_import/playlist_import_result.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/features/playlists/add_songs_sheet.dart';
import 'package:music_player/features/playlists/add_to_playlist_sheet.dart';
import 'package:music_player/features/playlists/import/playlist_import_sheet.dart';
import 'package:music_player/features/playlists/playlist_name_sheet.dart';
import 'package:music_player/features/playlists/playlist_routes.dart';
import 'package:music_player/features/playlists/smart/add_rule_sheet.dart';
import 'package:music_player/features/playlists/smart/rule_sheet.dart';
import 'package:music_player/features/playlists/smart/smart_builder_page.dart';
import 'package:music_player/features/playlists/smart/smart_navigation.dart';

import '../../core/ui_test_kit.dart';
import 'layout_test_kit.dart';

/// One finished rule for every field.
SmartRule _readyRule(SmartField field) => switch (field) {
  SmartField.style => _with(field, ['Pop---K-pop', 'Electronic---']),
  SmartField.mood => _with(field, field.choices!.take(2).toList()).copyWith(needsAll: true),
  SmartField.key => _with(field, ['C major', 'A minor']),
  SmartField.language => _with(field, ['ja', 'pt']),
  SmartField.artist => _with(field, ['Test Artist']),
  SmartField.album => _with(field, ['Test Album']),
  SmartField.folder => _with(field, ['Music/']),
  SmartField.progression => _with(field, ['axis']),
  SmartField.length => const SmartRule(
    field: SmartField.length,
    op: SmartOp.between,
    number: 60,
    secondNumber: 240,
  ),
  SmartField.bpm || SmartField.year || SmartField.plays => SmartRule.start(field),
  _ => _with(field, [field.choices!.first]),
};

SmartRule _with(SmartField field, List<String> values) =>
    SmartRule.start(field).copyWith(values: values);

void main() {
  setUpAll(loadAppFonts);

  /// A smart playlist with a rule of every field.
  Future<void> seedSmart(AppDatabase db, List<int> _) async {
    final container = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
    await container.read(smartPlaylistRepositoryProvider).create('Made-up rules', [
      for (final field in SmartField.values) _readyRule(field),
    ]);
    container.dispose();
  }

  Future<int> smartId(WidgetTester tester) async => (await tester.runAsync(
    () => containerOf(tester).read(smartPlaylistRepositoryProvider).all(),
  ))!.single.id;

  Future<int> playlistId(WidgetTester tester) async => (await tester.runAsync(
    () => containerOf(tester).read(playlistRepositoryProvider).watchPlaylists().first,
  ))!.first.playlist.id;

  testWidgets('a playlist', (tester) async {
    await pumpLayoutApp(tester);
    final id = await playlistId(tester);
    await openLayout(tester, (context) => openPlaylistPage(context, id));
    await expectLayoutHolds(tester, 'A playlist');
  });

  testWidgets('Liked songs', (tester) async {
    await pumpLayoutApp(tester);
    await openLayout(tester, openFavouritesPage);
    await expectLayoutHolds(tester, 'Liked songs');
  });

  testWidgets('a smart playlist', (tester) async {
    await pumpLayoutApp(tester, seedMore: seedSmart);
    final id = await smartId(tester);
    await openLayout(tester, (context) => openSmartPlaylistPage(context, id));
    await expectLayoutHolds(tester, 'A smart playlist');
  });

  testWidgets('New playlist', (tester) async {
    await pumpLayoutApp(tester);
    await openLayout(tester, (context) {
      final l10n = AppLocalizations.of(context);
      unawaited(
        showPlaylistNameSheet(
          context,
          title: l10n.playlistsNew,
          subtitle: '',
          initialName: '',
          confirmLabel: l10n.playlistsCreate,
        ),
      );
    });
    await expectLayoutHolds(tester, 'New playlist');
  });

  testWidgets('Add songs', (tester) async {
    await pumpLayoutApp(tester);
    final id = await playlistId(tester);
    await openLayout(
      tester,
      (context) => showAddSongsSheet(context, playlistId: id, name: 'Made-up list'),
    );
    await expectLayoutHolds(tester, 'Add songs');
  });

  testWidgets('Add to playlist', (tester) async {
    await pumpLayoutApp(tester, seedMore: seedSmart);
    await openLayout(
      tester,
      (context) => showAddToPlaylistSheet(context, songId: 1, songTitle: 'Made-up song 1'),
    );
    await expectLayoutHolds(tester, 'Add to playlist');
  });

  testWidgets('an imported playlist', (tester) async {
    await pumpLayoutApp(tester);
    await openLayout(
      tester,
      (context) => showPlaylistImportSheet(
        context,
        const PlaylistImportDone(
          playlistId: 1,
          playlistName: 'Made-up list 2',
          baseName: 'Made-up list',
          songCount: 3,
          lineCount: 5,
          missing: [
            PlaylistFileEntry(location: '/storage/a.mp3', displayName: 'Made-up song 90'),
            PlaylistFileEntry(location: '/storage/b.mp3', displayName: 'Made-up song 91'),
          ],
        ),
      ),
    );
    await expectLayoutHolds(tester, 'Imported playlist');
  });

  Future<void> openBuilder(WidgetTester tester, {int? id}) => openLayout(
    tester,
    (context) => Navigator.of(
      context,
      rootNavigator: true,
    ).push(MaterialPageRoute<void>(builder: (_) => SmartBuilderPage(playlistId: id))),
  );

  testWidgets('New smart playlist', (tester) async {
    await pumpLayoutApp(tester);
    await openBuilder(tester);
    await expectLayoutHolds(tester, 'New smart playlist');
  });

  testWidgets('a smart playlist with every rule, and the discard question', (tester) async {
    await pumpLayoutApp(tester, seedMore: seedSmart);
    final id = await smartId(tester);
    await openBuilder(tester, id: id);
    final faults = await layoutFaultsOf(tester, 'Every rule');
    await tester.enterText(find.byType(TextField), 'Made-up new name');
    await tester.pump();
    await tester.binding.handlePopRoute();
    await settleLayout(tester);
    expect(find.byType(BottomSheetFrame), findsOne);
    faults.addAll(await layoutFaultsOf(tester, 'Discard smart playlist'));
    expectNoLayoutFaults(faults);
  });

  testWidgets('Add a rule', (tester) async {
    await pumpLayoutApp(tester);
    await openLayout(
      tester,
      (context) => showAddRuleSheet(context, usedFields: const {SmartField.style}),
    );
    await expectLayoutHolds(tester, 'Add a rule');
  });

  for (final kind in SmartValueKind.values) {
    testWidgets('the sheets of the ${kind.name} rules', (tester) async {
      await pumpLayoutApp(tester);
      final faults = <String>{};
      for (final field in SmartField.values.where((field) => field.kind == kind)) {
        await openLayout(
          tester,
          (context) =>
              showRuleSheet(context, rule: _readyRule(field), isNew: true, otherRules: const []),
        );
        faults.addAll(await layoutFaultsOf(tester, 'Rule ${field.name}'));
        Navigator.of(tester.element(find.byType(RuleSheet))).pop();
        await settleLayout(tester);
      }
      expectNoLayoutFaults(faults);
    });
  }
}
