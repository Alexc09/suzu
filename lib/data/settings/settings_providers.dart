import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import 'backup_settings_store.dart';
import 'default_pins.dart';
import 'desk_settings_store.dart';
import 'export_folder_store.dart';
import 'home_rows_store.dart';
import 'key_value_settings.dart';
import 'library_sort_store.dart';
import 'map_parts_store.dart';
import 'playback_session_store.dart';
import 'recent_searches_store.dart';
import 'settings_store.dart';
import 'shown_mixes_store.dart';
import 'sound_view_store.dart';
import 'music_places_store.dart';
import 'unfinished_trims_store.dart';
import 'unticked_folders_store.dart';

/// Where the data layer's settings are saved. The default keeps them in
/// memory (safe for tests and previews); lib/app overrides it with a
/// [JsonFileSettingsStore].
final sharedSettingsStoreProvider =
    Provider<SettingsStore>((ref) => InMemorySettingsStore());

final keyValueSettingsProvider = Provider<KeyValueSettings>(
    (ref) => KeyValueSettings(ref.watch(sharedSettingsStoreProvider)));

final homeRowsStoreProvider = Provider<HomeRowsStore>(
    (ref) => HomeRowsStore(ref.watch(keyValueSettingsProvider)));

final librarySortStoreProvider = Provider<LibrarySortStore>(
    (ref) => LibrarySortStore(ref.watch(keyValueSettingsProvider)));

final savedRecentSearchesProvider = Provider<SavedRecentSearches>(
    (ref) => SavedRecentSearches(ref.watch(keyValueSettingsProvider)));

final shownMixesStoreProvider = Provider<ShownMixesStore>((ref) =>
    ShownMixesStore(ref.watch(keyValueSettingsProvider), ref.watch(clockProvider)));

final defaultPinsSeederProvider = Provider<DefaultPinsSeeder>((ref) =>
    DefaultPinsSeeder(ref.watch(keyValueSettingsProvider),
        ref.watch(labelsRepositoryProvider)));

final backupSettingsStoreProvider = Provider<BackupSettingsStore>(
    (ref) => BackupSettingsStore(ref.watch(keyValueSettingsProvider)));

final mapPartsStoreProvider = Provider<MapPartsStore>(
    (ref) => MapPartsStore(ref.watch(keyValueSettingsProvider)));

final playbackSessionStoreProvider = Provider<PlaybackSessionStore>(
    (ref) => PlaybackSessionStore(ref.watch(keyValueSettingsProvider)));

final exportFolderStoreProvider = Provider<ExportFolderStore>(
    (ref) => ExportFolderStore(ref.watch(keyValueSettingsProvider)));

final musicPlacesStoreProvider = Provider<MusicPlacesStore>(
    (ref) => MusicPlacesStore(ref.watch(keyValueSettingsProvider)));

/// Whether the app looks in Music and Download and nowhere else, for the "no music" text that names
/// them. `MusicPlaceChanges` refreshes it.
final looksOnlyInMusicAndDownloadProvider = FutureProvider.autoDispose<bool>(
  (ref) async {
    final store = ref.watch(musicPlacesStoreProvider);
    return (await store.readRemoved()).isEmpty && (await store.read() ?? const []).isEmpty;
  },
);

final untickedFoldersStoreProvider = Provider<UntickedFoldersStore>(
    (ref) => UntickedFoldersStore(ref.watch(keyValueSettingsProvider)));

final unfinishedTrimsStoreProvider = Provider<UnfinishedTrimsStore>(
    (ref) => UnfinishedTrimsStore(ref.watch(keyValueSettingsProvider)));

final soundViewStoreProvider = Provider<SoundViewStore>(
    (ref) => SoundViewStore(ref.watch(keyValueSettingsProvider)));

final deskSettingsStoreProvider = Provider<DeskSettingsStore>(
    (ref) => DeskSettingsStore(ref.watch(keyValueSettingsProvider)));
