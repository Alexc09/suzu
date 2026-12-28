import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/delete/in_list_undo.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';
import 'package:music_player/features/library/library_groups.dart';
import 'package:music_player/features/library/song_list_page.dart';

import '../../core/ui_test_kit.dart';
import 'layout_test_kit.dart';

/// The messages with a button, and the strip of a deleted song in a list, hold their words in every
/// language, at normal and at large text.
void main() {
  setUpAll(loadAppFonts);

  // Not a name the kit knows as made up: a message with one is checked too.
  const name = 'Evening list';

  testWidgets('messages with a button', (tester) async {
    await pumpLayoutApp(tester);
    final faults = <String>{};
    final messages = <String, (String, String?) Function(AppLocalizations)>{
      'Renamed': (l10n) => (l10n.playlistsRenamed(name), null),
      'Removed from playlist': (l10n) => (l10n.playlistsRemoved(name), null),
      'Order saved': (l10n) => (l10n.playlistsOrderSaved, null),
      'Mix hidden': (l10n) => (l10n.homeMixHidden(name), null),
      'Note changed': (l10n) => (l10n.songNoteChanged, null),
      'Note deleted': (l10n) => (l10n.songNoteDeleted, null),
      'Filter is on': (l10n) => (l10n.playlistsFilterIsOn, l10n.playlistsUseMyOrder),
      'Smart playlist saved': (l10n) => (l10n.smartSavedNew(name, 14), l10n.smartOpen),
    };
    for (final MapEntry(key: page, value: wordsOf) in messages.entries) {
      faults.addAll(
        await layoutFaultsOf(
          tester,
          'Message $page',
          before: () async {
            final context = layoutContext(tester);
            final (message, action) = wordsOf(AppLocalizations.of(context));
            showAppSnackBar(
              context,
              message: message,
              onUndo: action == null ? () {} : null,
              action: action == null ? null : (label: action, onPressed: () {}),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 800));
            expect(find.text(message), findsOne, reason: page);
          },
        ),
      );
    }
    expectNoLayoutFaults(faults);
  });

  testWidgets('the strip of a deleted song', (tester) async {
    await pumpLayoutApp(tester);
    await openLayout(
      tester,
      (context) => pushSongList(
        context,
        kind: SongListKind.folder,
        title: name,
        group: const SongGroup(name: name, songIds: [1, 2, 3]),
      ),
    );
    final list = tester.widget<SongListPage>(find.byType(SongListPage)).listKey;
    await expectLayoutHolds(
      tester,
      'Undo strip',
      before: () async {
        containerOf(tester)
            .read(inListUndoProvider.notifier)
            .show(
              InListUndo(
                listKey: list,
                songIdsBefore: const [1, 99, 2, 3],
                songId: 99,
                title: name,
                onUndo: () {},
              ),
            );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 800));
        expect(find.byType(InListUndoStrip), findsOne);
      },
    );
  });
}
