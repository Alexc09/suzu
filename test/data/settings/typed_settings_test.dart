import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/settings/home_rows_store.dart';
import 'package:music_player/data/settings/key_value_settings.dart';
import 'package:music_player/data/settings/library_sort_store.dart';
import 'package:music_player/data/settings/recent_searches_store.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/settings/shown_mixes_store.dart';

import '../test_kit.dart';

/// Counts reads, to prove the store is read once.
class _CountingStore extends InMemorySettingsStore {
  _CountingStore([super.initial]);
  int readCount = 0;

  @override
  Future<Map<String, Object?>> read() {
    readCount++;
    return super.read();
  }
}

void main() {
  group('key-value settings', () {
    test('reads the store once and keeps keys it does not know', () async {
      final store = _CountingStore({'themeMode': 'dark'});
      final settings = KeyValueSettings(store);
      await settings.write('a', 1);
      await settings.write('b', ['x']);
      expect(await settings.read('a'), 1);
      expect(store.readCount, 1);
      expect(store.saved, {'themeMode': 'dark', 'a': 1, 'b': ['x']});
    });

    test('settings the app no longer has are gone after the next write, and a restore', () async {
      const retired = {'nowPlaying.style': 'minimal', 'colourSource': 'materialYou'};
      final store = InMemorySettingsStore({...retired, 'themeMode': 'dark'});
      final settings = KeyValueSettings(store);
      expect(await settings.readAll(), {'themeMode': 'dark'});
      await settings.write('a', 1);
      expect(store.saved, {'themeMode': 'dark', 'a': 1});
      await settings.replaceAll({...retired, 'themeMode': 'light'});
      expect(store.saved, {'themeMode': 'light'});
    });

    test('writes land in call order; null removes a key', () async {
      final store = InMemorySettingsStore();
      final settings = KeyValueSettings(store);
      final first = settings.write('a', 1);
      final second = settings.write('a', 2);
      await Future.wait([first, second]);
      expect(store.saved, {'a': 2});
      await settings.write('a', null);
      expect(store.saved, isEmpty);
      expect(store.writeCount, 3);
    });

    test('a value of the wrong type reads as empty', () {
      expect(stringListOf('oops'), isEmpty);
      expect(stringListOf(['a', 3, 'b']), ['a', 'b']);
    });
  });

  test('Home rows: hidden and collapsed survive a restart', () async {
    final store = InMemorySettingsStore();
    final rows = HomeRowsStore(KeyValueSettings(store));
    await rows.setHidden('mix-3', isHidden: true);
    await rows.setCollapsed('more-like', isCollapsed: true);
    await rows.setCollapsed('mix-1', isCollapsed: true);
    await rows.setCollapsed('mix-1', isCollapsed: false);

    final reopened = HomeRowsStore(KeyValueSettings(store));
    expect(await reopened.hiddenRows(), {'mix-3'});
    expect(await reopened.collapsedRows(), {'more-like'});
  });

  test('Library sort: saved, read back; damaged reads as none', () async {
    final store = InMemorySettingsStore();
    final sort = LibrarySortStore(KeyValueSettings(store));
    expect(await sort.read(), isNull);
    const choice = SavedSongSort(sortKeyName: 'dateAdded', isDescending: true);
    await sort.save(choice);
    expect(await LibrarySortStore(KeyValueSettings(store)).read(), choice);

    final damaged = InMemorySettingsStore(
        {LibrarySortStore.sortKeyKey: 3, LibrarySortStore.isDescendingKey: 'x'});
    expect(await LibrarySortStore(KeyValueSettings(damaged)).read(), isNull);
  });

  group('recent searches', () {
    test('newest first, no duplicates (case ignored), capped', () async {
      final recent = SavedRecentSearches(KeyValueSettings(InMemorySettingsStore()));
      await recent.add('yoasobi', maxCount: 3);
      await recent.add('IU', maxCount: 3);
      await recent.add('  ', maxCount: 3);
      await recent.add('YOASOBI ', maxCount: 3);
      await recent.add('ado', maxCount: 3);
      expect(await recent.add('lisa', maxCount: 3), ['lisa', 'ado', 'YOASOBI']);
      expect(await recent.load(), ['lisa', 'ado', 'YOASOBI']);
      await recent.clear();
      expect(await recent.load(), isEmpty);
    });
  });

  group('mixes shown yesterday', () {
    test('answers for yesterday only and keeps two days', () async {
      final store = InMemorySettingsStore();
      final clock = FixedClock(DateTime(2026, 3, 1, 23, 50));
      final shown = ShownMixesStore(KeyValueSettings(store), clock.asClock);
      await shown.recordShown([2, 5]);
      expect(await shown.shownYesterday(), isEmpty);

      clock.now = DateTime(2026, 3, 2, 8);
      await shown.recordShown([1]);
      await shown.recordShown([1, 4]);
      expect(await shown.shownYesterday(), {2, 5});
      expect(await shown.wasShownYesterday(5), isTrue);
      expect(await shown.wasShownYesterday(1), isFalse);

      clock.now = DateTime(2026, 3, 3, 0, 5);
      await shown.recordShown([7]);
      expect(await shown.shownYesterday(), {1, 4});
      expect(store.saved[ShownMixesStore.shownByDayKey],
          {'2026-03-02': [1, 4], '2026-03-03': [7]});
    });

    test('day keys are local calendar days', () {
      expect(dayKey(DateTime(2026, 1, 9, 23, 59)), '2026-01-09');
    });
  });

  test('analysis progress: without the real job, analysis is done and not running', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    // Riverpod 3 pauses a provider nobody listens to.
    container.listen(analysisProgressProvider, (_, _) {});
    expect(
      await container.read(analysisProgressProvider.future),
      AnalysisProgress.done,
    );
    expect(container.read(isAnalysisRunningProvider), isFalse);
  });
}
