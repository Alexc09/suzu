import '../../../data/settings/backup_settings_store.dart';
import '../../../data/settings/battery_helper_store.dart';
import '../../../data/settings/delete_without_asking_store.dart';
import '../../../data/settings/export_folder_store.dart';
import '../../../data/settings/per_phone_settings.dart' as data;
import '../../../data/settings/music_places_store.dart';
import '../../../data/settings/playback_session_store.dart';
import '../../../data/settings/shown_mixes_store.dart';
import '../../../data/settings/unfinished_trims_store.dart';
import '../../../data/settings/unticked_folders_store.dart';
import '../app_settings.dart';

/// Settings keys that belong to this phone: a backup never holds them and a restore never
/// replaces them (docs/backup-format.md › Settings kept per phone). Every other key, also one
/// added later, is backed up.
bool isPerPhoneSetting(String key) =>
    BackupSettingsStore.isPerPhoneKey(key) || _perPhoneKeys.contains(key);

const Set<String> _perPhoneKeys = {
  // Whether this phone finished the first-start screens.
  AppSettings.onboardingKey,
  // The phone brand picked in the Battery helper.
  BatteryHelperStore.pickedMakerKey,
  // Delete without asking: it works on top of this phone's Android permission, and a restore must
  // never make deletes silent.
  DeleteWithoutAskingStore.choiceKey,
  // Which Home mixes this phone showed lately; mixes come from this phone's analysis.
  ShownMixesStore.shownByDayKey,
  // "Playing from" and shuffle of the queue in this phone's player.
  PlaybackSessionStore.sessionKey,
  // The playlist export folder: its access grant works only on the phone that picked it.
  ExportFolderStore.folderKey,
  // The music folders the user unticked; folder paths and the folder list differ per phone, and
  // the ticked ones (the music_folders table) are not in a backup either.
  UntickedFoldersStore.untickedKey,
  // The folders added to and removed from "Places to look for music": paths differ per phone.
  MusicPlacesStore.addedKey,
  MusicPlacesStore.removedKey,
  // Trims the app's end cut short: paths differ per phone.
  UnfinishedTrimsStore.notesKey,
  // The main tab the user was on last ("Open the app on › Last page").
  data.lastTabKey,
};
