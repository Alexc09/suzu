import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/format/clock_time_format.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/tab_page_scaffold.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';

import 'package:music_player/data/analysis/analysis_running.dart';

import 'about_page.dart';
import 'analysis_settings_rows.dart';
import 'all_chords/all_chords_row.dart';
import 'analysis_settings_view_model.dart';
import 'backup/backup_settings_group.dart';
import 'battery_helper/battery_helper_page.dart';
import 'delete_without_asking/delete_without_asking_row.dart';
import 'app_settings_view_model.dart';
import 'look_section.dart';
import 'open_source_sheet.dart';
import 'reanalyse_sheet.dart';
import 'car_section.dart';
import 'chords_section.dart';
import 'lyrics_section.dart';
import 'playback/playback_settings_row.dart';
import 'settings_ports.dart';
import 'whats_new/whats_new_row.dart';
import '../../core/widgets/settings_group.dart';

/// Settings (spec §4.20): Library, Playback, Sound, AI features, Lyrics, Chords, Car and
/// Bluetooth, Backup, Look and About.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key, this.startsAtChords = false});

  /// Opens with the group Chords at the top (from the chords in Now playing).
  final bool startsAtChords;

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final GlobalKey _chordsKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.startsAtChords) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToChords();
        // Rows above can appear a moment later, when what they show has been read.
        final opening = ModalRoute.of(context)?.animation;
        void onStatus(AnimationStatus status) {
          if (!status.isCompleted) return;
          opening?.removeStatusListener(onStatus);
          if (mounted) WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToChords());
        }

        opening?.addStatusListener(onStatus);
      });
    }
  }

  void _scrollToChords() {
    final group = mounted ? _chordsKey.currentContext : null;
    if (group == null) return;
    final box = group.findRenderObject()!;
    final position = Scrollable.of(group).position;
    // The top bar lies over the list.
    final top =
        RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset -
        MediaQuery.paddingOf(context).top -
        AppSizes.topBarHeight;
    position.jumpTo(top.clamp(0, position.maxScrollExtent));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TabPageScaffold(
      title: l10n.pageSettings,
      hasAppButtons: false,
      slivers: [
        SliverToBoxAdapter(child: LargePageTitle(l10n.pageSettings)),
        const SliverToBoxAdapter(child: _LibraryGroup()),
        const SliverToBoxAdapter(child: _PlaybackGroup()),
        const SliverToBoxAdapter(child: _SoundGroup()),
        const SliverToBoxAdapter(child: _AiGroup()),
        const SliverToBoxAdapter(child: LyricsSection()),
        SliverToBoxAdapter(child: ChordsSection(key: _chordsKey)),
        const SliverToBoxAdapter(child: CarSection()),
        const SliverToBoxAdapter(child: BackupSettingsGroup()),
        const SliverToBoxAdapter(child: LookSection()),
        const SliverToBoxAdapter(child: _AboutGroup()),
        const SliverToBoxAdapter(child: EssentiaCredit()),
      ],
    );
  }
}

class _AboutGroup extends ConsumerWidget {
  const _AboutGroup();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final allFeaturesPage = ref.watch(settingsAllFeaturesPageProvider);
    void open(WidgetBuilder page) =>
        Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(builder: page));
    return SettingsGroup(
      label: l10n.settingsGroupAbout,
      children: [
        if (allFeaturesPage != null)
          OptionRow(
            icon: AppIcons.apps,
            title: l10n.allFeaturesTitle,
            subtitle: l10n.allFeaturesRowSubtitle,
            trailing: const _Chevron(),
            onTap: () => open(allFeaturesPage),
          ),
        const WhatsNewRow(),
        OptionRow(
          icon: AppIcons.info,
          title: l10n.settingsAbout,
          subtitle: l10n.settingsAboutSubtitle,
          trailing: const _Chevron(),
          onTap: () => open((_) => const AboutPage()),
        ),
        OptionRow(
          icon: AppIcons.codeIcon,
          title: l10n.settingsOpenSourceTitle,
          subtitle: l10n.settingsOpenSourceRowSubtitle,
          trailing: const _Chevron(),
          onTap: () => showOpenSourceSheet(context),
        ),
      ],
    );
  }
}

class _LibraryGroup extends ConsumerWidget {
  const _LibraryGroup();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final foldersPage = ref.watch(settingsMusicFoldersPageProvider);
    final rescan = ref.watch(settingsRescanProvider);
    if (foldersPage == null && rescan == null) return const SizedBox.shrink();
    return SettingsGroup(
      label: l10n.settingsGroupLibrary,
      children: [
        if (foldersPage != null)
          OptionRow(
            icon: AppIcons.folder,
            title: l10n.settingsMusicFolders,
            subtitle: l10n.settingsMusicFoldersSubtitle,
            trailing: const _Chevron(),
            onTap: () => Navigator.of(
              context,
              rootNavigator: true,
            ).push(MaterialPageRoute<void>(builder: foldersPage)),
          ),
        if (rescan != null) _RescanRow(rescan: rescan),
        const DeleteWithoutAskingRow(),
      ],
    );
  }
}

/// "Rescan library": runs in place, with the status as its subtitle and a thin bar while it
/// runs (spec §4.20).
class _RescanRow extends ConsumerWidget {
  const _RescanRow({required this.rescan});

  final Future<void> Function(BuildContext context) rescan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(settingsScanStatusProvider);
    final songCount = status.songCount;
    final isRunning = status.activity == SettingsScanActivity.running;
    final checkedAt = status.checkedAt;
    final subtitle = switch (status.activity) {
      SettingsScanActivity.running => l10n.settingsRescanRunning,
      SettingsScanActivity.finishedNoChanges when songCount != null && checkedAt != null =>
        l10n.libraryScanNoChanges(songCount, formatClockTime(context, checkedAt)),
      SettingsScanActivity.finishedWithChanges when songCount != null => l10n.libraryScanChanged(
        songCount,
      ),
      SettingsScanActivity.accessLost => l10n.settingsRescanAccessLost,
      SettingsScanActivity.failed => l10n.settingsRescanFailed,
      _ => songCount == null ? null : l10n.libraryScanSongsFound(songCount),
    };
    return Semantics(
      liveRegion: true,
      child: OptionRow(
        icon: AppIcons.refresh,
        title: l10n.settingsRescan,
        subtitle: subtitle,
        below: isRunning ? const LinearProgressIndicator() : null,
        onTap: isRunning ? null : () => rescan(context),
      ),
    );
  }
}

class _AiGroup extends ConsumerWidget {
  const _AiGroup();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isAiEnabled = ref.watch(appSettingsProvider.select((s) => s.isAiEnabled));
    final progress = ref.watch(analysisProgressProvider).value;
    return SettingsGroup(
      label: l10n.settingsGroupAi,
      children: [
        SettingsSwitchRow(
          icon: AppIcons.autoAwesome,
          title: l10n.settingsAiSwitch,
          subtitle: [
            isAiEnabled ? aiOnSubtitle(l10n, progress) : l10n.settingsAiOffSubtitle,
            if (progress != null && progress.hasSongsLeft) l10n.settingsAiOnPhone,
          ].join('\n'),
          value: isAiEnabled,
          onChanged: (isOn) => _setAi(context, ref, isOn),
        ),
        if (isAiEnabled) ...analysisSettingsRows(context, ref),
        if (isAiEnabled)
          OptionRow(
            icon: AppIcons.restartAlt,
            title: l10n.settingsReanalyse,
            subtitle: l10n.settingsReanalyseSubtitle,
            onTap: ref.watch(reanalyseCountsProvider).value?.songCount == 0
                ? null
                : () => confirmReanalyse(context, ref),
          ),
        if (isAiEnabled) const AllChordsRow(),
      ],
    );
  }

  Future<void> _setAi(BuildContext context, WidgetRef ref, bool isOn) async {
    final settings = ref.read(analysisSettingsProvider.notifier);
    final l10n = AppLocalizations.of(context);
    await settings.setAiEnabled(isOn);
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      message: isOn ? l10n.settingsAiOnSnack : l10n.settingsAiOffSnack,
      onUndo: () => settings.setAiEnabled(!isOn),
    );
  }
}

/// Playback (milestone 2): for now only the battery helper row (design `set-battery`).
class _PlaybackGroup extends StatelessWidget {
  const _PlaybackGroup();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SettingsGroup(
      label: l10n.settingsGroupPlayback,
      children: [
        const PlaybackSettingsRow(),
        OptionRow(
          icon: AppIcons.batteryAlert,
          title: l10n.settingsBatteryHelper,
          subtitle: l10n.settingsBatteryHelperSubtitle,
          trailing: const _Chevron(),
          onTap: () => Navigator.of(
            context,
            rootNavigator: true,
          ).push(MaterialPageRoute<void>(builder: (_) => const BatteryHelperPage())),
        ),
      ],
    );
  }
}

/// Sound (design `set-eq` / `set-loudness`): "EQ & FX" opens that sheet, "Loudness levelling" the
/// equalizer page at loudness levelling.
class _SoundGroup extends ConsumerWidget {
  const _SoundGroup();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final soundPage = ref.watch(settingsSoundPageProvider);
    final openEffects = ref.watch(settingsOpenEffectsProvider);
    if (soundPage == null) return const SizedBox.shrink();
    void open({required bool showLevelling}) => Navigator.of(
      context,
      rootNavigator: true,
    ).push(MaterialPageRoute<void>(builder: (_) => soundPage(showLevelling: showLevelling)));
    return SettingsGroup(
      label: l10n.soundSettingsGroup,
      children: [
        if (openEffects != null)
          OptionRow(
            icon: AppIcons.equalizer,
            title: l10n.effectsTitle,
            subtitle: l10n.effectsSettingsSubtitle,
            trailing: const _Chevron(),
            onTap: () => openEffects(context),
          ),
        OptionRow(
          icon: AppIcons.volumeUp,
          title: l10n.soundSettingsLevelling,
          subtitle: l10n.soundSettingsLevellingSubtitle,
          trailing: const _Chevron(),
          onTap: () => open(showLevelling: true),
        ),
      ],
    );
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) =>
      Icon(AppIcons.chevronRight, color: context.colors.onSurfaceVariant);
}

/// The Essentia credit the model licence requires (spec §4.20 footer).
class EssentiaCredit extends StatelessWidget {
  const EssentiaCredit({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.textSide,
      AppSpacing.xs,
      AppSpacing.textSide,
      AppSpacing.lg,
    ),
    // Design `.credit` (tonal-app.css:287): 12/17.
    child: Text(
      AppLocalizations.of(context).settingsEssentiaCredit,
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: context.colors.onSurfaceVariant, height: 17 / 12),
    ),
  );
}
