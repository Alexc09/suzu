import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/settings/export_folder_store.dart';
import 'package:music_player/data/settings/per_phone_settings.dart';
import 'package:music_player/data/settings/unfinished_trims_store.dart';
import 'package:music_player/features/settings/backup/per_phone_settings.dart';

void main() {
  test('the export folder stays on this phone: its access grant works only here', () {
    expect(ExportFolderStore.folderKey, 'export.folder');
    expect(isPerPhoneSetting(ExportFolderStore.folderKey), isTrue);
  });

  test('the last main tab stays on this phone', () {
    expect(lastTabKey, 'playback.lastTab');
    expect(isPerPhoneSetting(lastTabKey), isTrue);
  });

  test('the note of a trim stays on this phone: it names a path', () {
    expect(UnfinishedTrimsStore.notesKey, 'trimSong.unfinished');
    expect(isPerPhoneSetting(UnfinishedTrimsStore.notesKey), isTrue);
  });

  test('ordinary settings are still backed up', () {
    expect(isPerPhoneSetting('themeMode'), isFalse);
  });
}
