import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/settings/export_folder_store.dart';
import 'package:music_player/features/settings/backup/per_phone_settings.dart';

void main() {
  test('the export folder stays on this phone: its access grant works only here', () {
    expect(ExportFolderStore.folderKey, 'export.folder');
    expect(isPerPhoneSetting(ExportFolderStore.folderKey), isTrue);
  });

  test('ordinary settings are still backed up', () {
    expect(isPerPhoneSetting('themeMode'), isFalse);
  });
}
