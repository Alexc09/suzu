import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:music_player/core/glass/glass.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/settings_group.dart';
import '../../../core/widgets/undo_snackbar.dart';
import '../../../core/widgets/page_bar.dart';
import 'playback_settings.dart';
import 'playback_settings_view_model.dart';

/// Settings › Playback (design tonal-settings.js `renderPlayback`): Between songs (gapless,
/// fade between songs, fade on pause and play), Starting and stopping (start page, resume after
/// a call, headphones, keep the queue) and Advanced (skip silence). Every change applies at once.
class PlaybackPage extends ConsumerWidget {
  const PlaybackPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(playbackSettingsProvider).value;
    final viewModel = ref.read(playbackSettingsProvider.notifier);
    return PageScaffold(
      title: l10n.playbackPageTitle,
      body: settings == null
          ? const SizedBox.shrink()
          : PageListView(
              children: [
                const SizedBox(height: AppSpacing.sm),
                SettingsGroup(
                  label: l10n.playbackGroupBetweenSongs,
                  children: [
                    SettingsSwitchRow(
                      icon: AppIcons.joinInner,
                      title: l10n.playbackGapless,
                      subtitle: l10n.playbackGaplessSubtitle,
                      value: settings.isGapless,
                      onChanged: viewModel.setGapless,
                    ),
                    OptionRow(
                      icon: AppIcons.blurLinear,
                      title: l10n.playbackSongFade,
                      subtitle: _fadeSubtitle(l10n, settings.songFade),
                      isTopAligned: true,
                      below: GlassChoice<SongFade>(
                        fillsWidth: false,
                        semanticLabel: l10n.playbackSongFade,
                        picked: settings.songFade,
                        options: [
                          (SongFade.off, l10n.playbackSongFadeOff),
                          (SongFade.short, l10n.playbackSongFadeShort),
                          (SongFade.long, l10n.playbackSongFadeLong),
                        ],
                        onPicked: viewModel.setSongFade,
                      ),
                    ),
                    SettingsSwitchRow(
                      icon: AppIcons.volumeDown,
                      title: l10n.playbackFadeOnPause,
                      subtitle: l10n.playbackFadeOnPauseSubtitle,
                      value: settings.isFadeOnPauseOn,
                      onChanged: viewModel.setFadeOnPause,
                    ),
                  ],
                ),
                SettingsGroup(
                  label: l10n.playbackGroupStartStop,
                  children: [
                    OptionRow(
                      icon: AppIcons.home,
                      title: l10n.playbackStartPage,
                      isTopAligned: true,
                      below: GlassChoice<StartPage>(
                        fillsWidth: false,
                        semanticLabel: l10n.playbackStartPage,
                        picked: settings.startPage,
                        options: [
                          (StartPage.home, l10n.playbackStartHome),
                          (StartPage.library, l10n.playbackStartLibrary),
                          (StartPage.last, l10n.playbackStartLast),
                        ],
                        onPicked: (page) => _setStartPage(context, ref, page),
                      ),
                    ),
                    SettingsSwitchRow(
                      icon: AppIcons.call,
                      title: l10n.playbackResumeAfterCall,
                      subtitle: l10n.playbackResumeAfterCallSubtitle,
                      value: settings.isResumeAfterCallOn,
                      onChanged: viewModel.setResumeAfterCall,
                    ),
                    SettingsSwitchRow(
                      icon: AppIcons.headphones,
                      title: l10n.playbackHeadphones,
                      subtitle: l10n.playbackHeadphonesSubtitle,
                      value: settings.isPlayOnHeadphonesOn,
                      onChanged: viewModel.setPlayOnHeadphones,
                    ),
                    SettingsSwitchRow(
                      icon: AppIcons.queueMusic,
                      title: l10n.playbackKeepQueue,
                      subtitle: l10n.playbackKeepQueueSubtitle,
                      value: settings.isKeepQueueOn,
                      onChanged: viewModel.setKeepQueue,
                    ),
                  ],
                ),
                SettingsGroup(
                  label: l10n.playbackGroupAdvanced,
                  children: [
                    SettingsSwitchRow(
                      icon: AppIcons.fastForward,
                      title: l10n.playbackSkipSilence,
                      subtitle: l10n.playbackSkipSilenceSubtitle,
                      value: settings.isSkipSilenceOn,
                      onChanged: viewModel.setSkipSilence,
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  String _fadeSubtitle(AppLocalizations l10n, SongFade fade) => switch (fade) {
    SongFade.off => l10n.playbackSongFadeOffSubtitle,
    SongFade.short => l10n.playbackSongFadeShortSubtitle,
    SongFade.long => l10n.playbackSongFadeLongSubtitle,
  };

  /// Design: a snackbar says where the app opens next time.
  Future<void> _setStartPage(BuildContext context, WidgetRef ref, StartPage page) async {
    final l10n = AppLocalizations.of(context);
    await ref.read(playbackSettingsProvider.notifier).setStartPage(page);
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      message: switch (page) {
        StartPage.home => l10n.playbackStartSnack(l10n.playbackStartHome),
        StartPage.library => l10n.playbackStartSnack(l10n.playbackStartLibrary),
        StartPage.last => l10n.playbackStartLastSnack,
      },
    );
  }
}
