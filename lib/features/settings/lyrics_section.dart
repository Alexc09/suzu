import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/settings_group.dart';
import '../../data/lyrics/lyrics_settings.dart';
import '../../platform/song_lyrics_service.dart';

/// Reads `.lrc` files for the "Read lyrics files" row. The app fills it in with the platform
/// service; null (tests, before wiring) hides the row.
final settingsLyricsFilesProvider = Provider<SongLyricsService?>((ref) => null);

/// Whether `.lrc` files next to songs can be read; false only on Android 10 until the user
/// picks the music folder.
final _canReadLyricsFilesProvider = FutureProvider.autoDispose<bool>((ref) async {
  final files = ref.watch(settingsLyricsFilesProvider);
  return files == null || await files.canReadLyricsFiles();
});

/// Settings › Lyrics (spec §4.20): Find lyrics online (off), Show translation (on), Karaoke
/// (word by word) (on). On Android 10 a placeholder row (waiting on design) picks the music
/// folder so `.lrc` files can be read.
class LyricsSection extends ConsumerWidget {
  const LyricsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(lyricsSettingsProvider);
    final controller = ref.read(lyricsSettingsProvider.notifier);
    final canReadFiles = ref.watch(_canReadLyricsFilesProvider).value ?? true;
    return SettingsGroup(
      label: l10n.settingsGroupLyrics,
      children: [
        SettingsSwitchRow(
          icon: AppIcons.travelExplore,
          title: l10n.settingsLyricsOnline,
          subtitle: settings.isOnlineLookupOn
              ? l10n.lyricsOnlineNote
              : l10n.settingsLyricsOnlineOff,
          value: settings.isOnlineLookupOn,
          onChanged: controller.setOnlineLookup,
        ),
        SettingsSwitchRow(
          icon: AppIcons.translate,
          title: l10n.settingsLyricsTranslation,
          subtitle: l10n.settingsLyricsTranslationSubtitle,
          value: settings.showsTranslation,
          onChanged: controller.setShowTranslation,
        ),
        SettingsSwitchRow(
          icon: AppIcons.lyrics,
          title: l10n.settingsLyricsKaraoke,
          subtitle: l10n.settingsLyricsKaraokeSubtitle,
          value: settings.isKaraokeWordByWord,
          onChanged: controller.setKaraokeWordByWord,
        ),
        if (!canReadFiles)
          OptionRow(
            icon: AppIcons.folder,
            title: l10n.settingsLyricsFiles,
            subtitle: l10n.settingsLyricsFilesSubtitle,
            onTap: () => _pickMusicFolder(ref),
          ),
      ],
    );
  }

  Future<void> _pickMusicFolder(WidgetRef ref) async {
    final files = ref.read(settingsLyricsFilesProvider);
    if (files == null) return;
    try {
      await files.requestLyricsFilesAccess();
    } on StateError {
      return; // The folder picker is already open.
    }
    if (ref.context.mounted) ref.invalidate(_canReadLyricsFilesProvider);
  }
}
