import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/smart_playlist_repository.dart';
import 'package:music_player/features/playlists/playlist_name_sheet.dart';
import 'package:music_player/features/playlists/smart/smart_builder_page.dart';
import 'package:music_player/features/playlists/smart/smart_navigation.dart';

import '../../core/ui_test_kit.dart';
import 'playlist_test_kit.dart';

/// A database that is busy (a scan being saved) for [_busy] before each answer.
class _BusyRepository extends SmartPlaylistRepository {
  _BusyRepository(super.db, super.clock, super.facts, super.playRule);

  static const _busy = Duration(milliseconds: 400);

  /// The next call fails, as a full disk makes it.
  bool isNextFailing = false;
  int deleteCount = 0;

  Future<void> _wait() async {
    await Future<void>.delayed(_busy);
    if (isNextFailing) {
      isNextFailing = false;
      throw StateError('disk full');
    }
  }

  @override
  Future<AnyPlaylistNameCheck> checkName(
    String typed, {
    int? exceptSmartPlaylistId,
    int? exceptPlaylistId,
    Iterable<String> alsoTaken = const [],
  }) async {
    await _wait();
    return super.checkName(
      typed,
      exceptSmartPlaylistId: exceptSmartPlaylistId,
      exceptPlaylistId: exceptPlaylistId,
      alsoTaken: alsoTaken,
    );
  }

  @override
  Future<SmartPlaylist?> delete(int id) async {
    deleteCount++;
    await _wait();
    return super.delete(id);
  }
}

/// A second tap while the first one still works never closes the page below.
void main() {
  late AppDatabase db;
  late _BusyRepository repository;
  late List<String?> names;

  setUpAll(loadAppFonts);

  Future<void> open(
    WidgetTester tester,
    void Function(BuildContext context, WidgetRef ref) onOpen,
  ) async {
    usePhoneWindow(tester);
    names = [];
    (db, _) = await seededDatabase();
    await tester.pumpWidget(
      pageApp(
        db,
        Consumer(
          builder: (context, ref, _) => Scaffold(
            body: TextButton(
              onPressed: () => onOpen(context, ref),
              child: const Text('PAGE BELOW'),
            ),
          ),
        ),
        overrides: [
          smartPlaylistRepositoryProvider.overrideWith(
            (ref) => repository = _BusyRepository(
              db,
              ref.watch(clockProvider),
              ref.watch(songFactsRepositoryProvider),
              ref.watch(tuningProvider).plays,
            ),
          ),
        ],
      ),
    );
    ProviderScope.containerOf(
      tester.element(find.text('PAGE BELOW')),
    ).read(smartPlaylistRepositoryProvider);
    await tester.runAsync(() => repository.create('Quiet', smartRulesFromJsonText('[]')));
    await settle(tester);
    await tester.tap(find.text('PAGE BELOW'));
    await settle(tester);
    await settle(tester);
  }

  Future<void> openNameSheet(WidgetTester tester) => open(
    tester,
    (context, ref) async => names.add(
      await showPlaylistNameSheet(
        context,
        title: 'New playlist',
        subtitle: 'Name it',
        initialName: 'Gym',
        confirmLabel: 'Create',
      ),
    ),
  );

  Future<void> openBuilder(WidgetTester tester) =>
      open(tester, (context, ref) => openSmartBuilder(context, ref, playlistId: 1));

  Future<void> twice(WidgetTester tester, Future<void> Function() act) async {
    await act();
    await tester.pump(const Duration(milliseconds: 150));
    await act();
    await settle(tester);
    await settle(tester);
    await settle(tester);
  }

  /// Presses [label]; its work fails. The error goes to the test instead of ending it.
  Future<void> failOnce(WidgetTester tester, String label) async {
    final button = tester.widget<PillButton>(find.widgetWithText(PillButton, label));
    final errors = <Object>[];
    runZonedGuarded(() => button.onPressed!(), (error, _) => errors.add(error));
    await settle(tester);
    expect(errors, [isStateError]);
  }

  void expectOnlyThePageBelow() {
    expect(find.byType(PlaylistNameSheet), findsNothing);
    expect(find.byType(SmartBuilderPage), findsNothing);
    expect(find.text('PAGE BELOW'), findsOneWidget);
  }

  testWidgets('Create tapped twice', (tester) async {
    await openNameSheet(tester);
    final create = tester.getCenter(find.text('Create'));
    await twice(tester, () => tester.tapAt(create));
    expectOnlyThePageBelow();
    expect(names, ['Gym']);
    await closeDatabase(tester, db);
  });

  testWidgets('Enter on the keyboard, then Create', (tester) async {
    await openNameSheet(tester);
    final create = tester.getCenter(find.text('Create'));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tapAt(create);
    await settle(tester);
    await settle(tester);
    await settle(tester);
    expectOnlyThePageBelow();
    expect(names, ['Gym']);
    await closeDatabase(tester, db);
  });

  testWidgets('Create, then Cancel while the name is checked', (tester) async {
    await openNameSheet(tester);
    await tester.tap(find.text('Create'));
    // The check ends while the sheet still slides away.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await settle(tester);
    expectOnlyThePageBelow();
    expect(names, [null]);
    await closeDatabase(tester, db);
  });

  testWidgets('Create works again after the check failed', (tester) async {
    await openNameSheet(tester);
    repository.isNextFailing = true;
    await failOnce(tester, 'Create');
    expect(find.byType(PlaylistNameSheet), findsOneWidget);
    await tester.tap(find.text('Create'));
    await settle(tester);
    await settle(tester);
    expectOnlyThePageBelow();
    expect(names, ['Gym']);
    await closeDatabase(tester, db);
  });

  testWidgets('Delete in the smart playlist builder tapped twice', (tester) async {
    await openBuilder(tester);
    final delete = tester.getCenter(find.textContaining('Delete').hitTestable().first);
    await twice(tester, () => tester.tapAt(delete));
    expectOnlyThePageBelow();
    expect(repository.deleteCount, 1);
    await closeDatabase(tester, db);
  });

  testWidgets('Delete works again after it failed', (tester) async {
    await openBuilder(tester);
    repository.isNextFailing = true;
    await failOnce(tester, 'Delete');
    expect(find.byType(SmartBuilderPage), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await settle(tester);
    await settle(tester);
    expectOnlyThePageBelow();
    await closeDatabase(tester, db);
  });
}
