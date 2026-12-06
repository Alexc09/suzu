import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/settings_group.dart';
import '../../../core/widgets/undo_snackbar.dart';
import 'playback_icons.dart';
import 'playback_settings.dart';
import 'playback_settings_view_model.dart';

/// Settings › Playback (design tonal-settings.js `renderPlayback`): Between songs (gapless,
/// fade between songs, fade on pause and play), Starting and stopping (start page, resume after
/// a call, headphones) and Advanced (skip silence). Every change applies at once.
class PlaybackPage extends ConsumerWidget {
  const PlaybackPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(playbackSettingsProvider).value;
    final viewModel = ref.read(playbackSettingsProvider.notifier);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: AppSizes.topBarHeight,
        title: Text(l10n.playbackPageTitle, style: context.appText.pageBarTitle),
      ),
      body: settings == null
          ? const SizedBox.shrink()
          : ListView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.xl,
              ),
              children: [
                const SizedBox(height: AppSpacing.sm),
                SettingsGroup(
                  label: l10n.playbackGroupBetweenSongs,
                  children: [
                    SettingsSwitchRow(
                      icon: PlaybackIcons.joinInner,
                      title: l10n.playbackGapless,
                      subtitle: l10n.playbackGaplessSubtitle,
                      value: settings.isGapless,
                      onChanged: viewModel.setGapless,
                    ),
                    SettingsRow(
                      icon: PlaybackIcons.blurLinear,
                      title: l10n.playbackSongFade,
                      subtitle: _fadeSubtitle(l10n, settings.songFade),
                      isTopAligned: true,
                      below: _Segments<SongFade>(
                        label: l10n.playbackSongFade,
                        selected: settings.songFade,
                        options: {
                          SongFade.off: l10n.playbackSongFadeOff,
                          SongFade.short: l10n.playbackSongFadeShort,
                          SongFade.long: l10n.playbackSongFadeLong,
                        },
                        onSelected: viewModel.setSongFade,
                      ),
                    ),
                    SettingsSwitchRow(
                      icon: PlaybackIcons.volumeDown,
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
                    SettingsRow(
                      icon: AppIcons.home,
                      title: l10n.playbackStartPage,
                      isTopAligned: true,
                      below: _Segments<StartPage>(
                        label: l10n.playbackStartPage,
                        selected: settings.startPage,
                        options: {
                          StartPage.home: l10n.playbackStartHome,
                          StartPage.library: l10n.playbackStartLibrary,
                          StartPage.last: l10n.playbackStartLast,
                        },
                        onSelected: (page) => _setStartPage(context, ref, page),
                      ),
                    ),
                    SettingsSwitchRow(
                      icon: PlaybackIcons.call,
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
                  ],
                ),
                SettingsGroup(
                  label: l10n.playbackGroupAdvanced,
                  children: [
                    SettingsSwitchRow(
                      icon: PlaybackIcons.fastForward,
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

/// The design's `.seg` on Settings sub-pages: buttons 44 high, 12 at the sides, at least 48
/// wide, a tick on the picked one (tonal-settings.css:9, 73; tonal-app.css:282-286).
class _Segments<T> extends StatelessWidget {
  const _Segments({
    required this.label,
    required this.selected,
    required this.options,
    required this.onSelected,
  });

  final String label;
  final T selected;
  final Map<T, String> options;
  final ValueChanged<T> onSelected;

  static const double _height = 44;
  static const double _minWidth = 48;
  static const double _tickSize = 18;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: SegmentedButton<T>(
      segments: [
        for (final MapEntry(:key, :value) in options.entries)
          ButtonSegment(value: key, label: Text(value, maxLines: 1, softWrap: false)),
      ],
      selected: {selected},
      showSelectedIcon: true,
      selectedIcon: const Icon(AppIcons.check, size: _tickSize),
      style: SegmentedButton.styleFrom(
        minimumSize: const Size(_minWidth, _height),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
      ),
      onSelectionChanged: (picked) => onSelected(picked.single),
    ),
  );
}
