import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/lyrics/lyrics_settings.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/now_playing/lyrics/lyrics_view_model.dart';

import 'lyrics_test_kit.dart';
import 'now_playing_test_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('lyrics found online are shown also when they can not be saved (full phone)', () async {
    final (db, ids) = await nowPlayingDatabase(analysed: const []);
    final fakes = LyricsFakes(isOnlineOn: true);
    // Nothing can be written there: every save throws FileSystemException.
    fakes.folder.deleteSync(recursive: true);
    File(fakes.folder.path).writeAsStringSync('');
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 6)),
        ...fakes.overrides,
      ],
    );
    container.listen(lyricsViewProvider(ids.first), (_, _) {});
    container.read(lyricsSettingsProvider);
    await Future<void>.delayed(Duration.zero);
    await container.read(lyricsViewProvider(ids.first).future);
    fakes.http.answer(200, lrclibAnswer(synced: madeUpLrc, plain: madeUpPlain));
    await container.read(lyricsViewProvider(ids.first).notifier).findOnline();
    final state = await container.read(lyricsViewProvider(ids.first).future);
    container.dispose();
    File(fakes.folder.path).deleteSync();
    await db.close();
    expect(state, isA<LyricsShown>());
  });
}
